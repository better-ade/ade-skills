// A strict reader for the Mermaid flowchart subset. Mermaid's own parser needs a DOM, so it is not used.
// Anything not recognised is an error: a partial graph is never returned.
import { Failure, LIMITS } from "./model.js";
const ID = /[\p{L}\p{N}_]+(?:[-.](?=[\p{L}\p{N}_])[\p{L}\p{N}_]+)*/uy;
const SPACE = /[ \t]*/y;
const SEPARATORS = /[ \t;]*/y;
const FULL_LINK = /(?:<|[ox](?=[-=.]))?(?:-{2,}[->xo]|={2,}[=>xo]|-\.+-[>xo]?|~{3,})/y;
const TEXT_LINK = /([<ox])?(--|==|-\.)(?![-=>.])/y;
const CLOSERS = {
    "--": /-{2,}[->xo]/g,
    "==": /={2,}[=>xo]/g,
    "-.": /(?<!\.)\.+-[>xo]?/g,
};
const KEYWORD = /(subgraph|end|direction|style|classDef|class|linkStyle|click|accTitle|accDescr)(?=[ \t;:{]|$)/y;
const FORBIDDEN_UNQUOTED = /[\[\](){}"|]/;
// Longest opener first.
const SHAPES = [
    ["(((", [[")))", "doublecircle"]]],
    ["([", [["])", "stadium"]]],
    ["[[", [["]]", "subroutine"]]],
    ["[(", [[")]", "cylinder"]]],
    ["((", [["))", "circle"]]],
    ["{{", [["}}", "hexagon"]]],
    ["[/", [["/]", "parallelogram"], ["\\]", "trapezoid"]]],
    ["[\\", [["\\]", "parallelogram-alt"], ["/]", "trapezoid-alt"]]],
    ["(", [[")", "round"]]],
    ["[", [["]", "rect"]]],
    ["{", [["}", "diamond"]]],
    [">", [["]", "asymmetric"]]],
];
const clean = (text) => text.replace(/<br[ \t]*\/?>/gi, " ").trim();
export function parseMermaid(source) {
    const lines = source.replace(/^\uFEFF/, "").split(/\r\n|\r|\n/);
    const graph = { nodes: [], edges: [], subgraphs: [], ignored: [] };
    const nodes = new Map();
    const labelled = new Set();
    const open = [];
    let headerSeen = false;
    let row = 0;
    let line = "";
    let pos = 0;
    const fail = (code, message) => {
        throw new Failure({ code, message, line: row + 1 });
    };
    const bad = (message) => fail("INVALID_SYNTAX", message);
    const match = (re) => {
        re.lastIndex = pos;
        const found = re.exec(line);
        if (found)
            pos = re.lastIndex;
        return found;
    };
    const skip = () => match(SPACE);
    /** The rest of the statement: up to a ";" that is not inside quotes. */
    const rest = () => {
        const start = pos;
        let quoted = false;
        for (; pos < line.length; pos++) {
            if (line[pos] === '"')
                quoted = !quoted;
            else if (line[pos] === ";" && !quoted)
                break;
        }
        return line.slice(start, pos).trim();
    };
    const quotedText = () => {
        const end = line.indexOf('"', pos + 1);
        if (end < 0)
            bad("A quoted label is not closed.");
        const text = line.slice(pos + 1, end);
        pos = end + 1;
        skip();
        // Mermaid "markdown strings" are wrapped in backticks inside the quotes.
        return clean(text.length > 1 && text.startsWith("`") && text.endsWith("`") ? text.slice(1, -1) : text);
    };
    const unquoted = (text) => {
        if (FORBIDDEN_UNQUOTED.test(text))
            bad("Quote a label that contains brackets, quotes or pipes.");
        if (!clean(text))
            bad("A label is empty.");
        return clean(text);
    };
    const shape = () => {
        const found = SHAPES.find(([o]) => line.startsWith(o, pos));
        if (!found)
            return undefined;
        const [opener, closers] = found;
        pos += opener.length;
        skip();
        if (line[pos] === '"') {
            const label = quotedText();
            const closer = closers.find(([c]) => line.startsWith(c, pos));
            if (!closer)
                return bad("A node shape is not closed.");
            pos += closer[0].length;
            return { label, shape: closer[1] };
        }
        let at = -1;
        let closer;
        for (const candidate of closers) {
            const i = line.indexOf(candidate[0], pos);
            if (i >= 0 && (at < 0 || i < at))
                [at, closer] = [i, candidate];
        }
        if (!closer)
            return bad("A node shape is not closed.");
        const label = unquoted(line.slice(pos, at));
        pos = at + closer[0].length;
        return { label, shape: closer[1] };
    };
    const node = () => {
        skip();
        const id = match(ID)?.[0] ?? bad("Expected a node id.");
        if (id === "end")
            bad('"end" cannot be a node id.');
        if (line[pos] === "@")
            fail("UNSUPPORTED_SYNTAX", 'The "@" syntax (edge ids, node metadata) is not read.');
        let found = nodes.get(id);
        if (!found) {
            if (nodes.size >= LIMITS.nodes)
                fail("TOO_LARGE", `More than ${LIMITS.nodes} nodes.`);
            found = { id, label: id, shape: "rect" };
            nodes.set(id, found);
            graph.nodes.push(found);
        }
        open.at(-1)?.members.add(id);
        const declared = shape();
        if (declared) {
            if (labelled.has(id) && found.label !== declared.label)
                (found.earlierLabels ??= []).push(found.label);
            found.label = declared.label;
            found.shape = declared.shape;
            labelled.add(id);
        }
        if (line.startsWith(":::", pos)) {
            pos += 3;
            const name = match(ID)?.[0] ?? bad("Expected a class name after :::.");
            graph.ignored.push(`:::${name}`);
        }
        return id;
    };
    const group = () => {
        const ids = [node()];
        for (skip(); line[pos] === "&"; skip()) {
            pos++;
            ids.push(node());
        }
        return ids;
    };
    const link = () => {
        let tail;
        let head;
        let label;
        const full = match(FULL_LINK);
        if (full) {
            tail = /^[<ox]/.test(full[0]) ? full[0][0] : "";
            head = full[0];
            skip();
            if (line[pos] === "|") {
                pos++;
                skip();
                if (line[pos] === '"') {
                    label = quotedText();
                    if (line[pos] !== "|")
                        bad("An edge label is not closed.");
                }
                else {
                    const end = line.indexOf("|", pos);
                    if (end < 0)
                        bad("An edge label is not closed.");
                    label = unquoted(line.slice(pos, end));
                    pos = end;
                }
                pos++;
            }
        }
        else {
            const opened = match(TEXT_LINK) ?? bad("Expected a link.");
            const closer = CLOSERS[opened[2]];
            tail = opened[1] ?? "";
            skip();
            const quoted = line[pos] === '"' ? quotedText() : undefined;
            closer.lastIndex = pos;
            const closed = closer.exec(line) ?? bad("A link is not closed.");
            const between = line.slice(pos, closed.index);
            if (quoted !== undefined && between.trim())
                bad("Unexpected text after a quoted edge label.");
            label = quoted ?? unquoted(between);
            pos = closer.lastIndex;
            head = opened[2] + closed[0];
        }
        const hasHead = /[>xo]$/.test(head);
        return {
            ...(label ? { label } : {}),
            style: head.includes("~") ? "invisible" : head.includes("=") ? "thick" : head.includes(".") ? "dotted" : "solid",
            arrow: tail && hasHead ? "both" : hasHead ? "forward" : "none",
        };
    };
    const chain = () => {
        let from = group();
        while (skip(), pos < line.length && line[pos] !== ";") {
            const style = link();
            const to = group();
            for (const a of from) {
                for (const b of to) {
                    if (graph.edges.length >= LIMITS.edges)
                        fail("TOO_LARGE", `More than ${LIMITS.edges} links.`);
                    graph.edges.push({ id: `e${graph.edges.length + 1}`, from: a, to: b, ...style });
                }
            }
            from = to;
        }
    };
    const subgraph = () => {
        const text = rest();
        const parts = /^([\p{L}\p{N}_.-]+)[ \t]*\[([^]*)\]$/u.exec(text);
        const generated = `subgraph${graph.subgraphs.length + 1}`;
        const unwrap = (t) => clean(/^"[^"]*"$/.test(t.trim()) ? t.trim().slice(1, -1) : t);
        let id = generated;
        let title = unwrap(text);
        if (parts)
            [id, title] = [parts[1], unwrap(parts[2])];
        else if (/^[\p{L}\p{N}_.-]+$/u.test(text))
            id = text;
        if (graph.subgraphs.length >= LIMITS.subgraphs)
            fail("TOO_LARGE", `More than ${LIMITS.subgraphs} subgraphs.`);
        if (graph.subgraphs.some((s) => s.id === id))
            bad("Two subgraphs have the same id.");
        const parent = open.at(-1);
        graph.subgraphs.push({ id, title, ...(parent ? { parent: parent.id } : {}) });
        open.push({ id, line: row, members: new Set() });
    };
    const statement = () => {
        const start = pos;
        const keyword = match(KEYWORD)?.[1];
        if (!keyword)
            return chain();
        if (keyword === "subgraph") {
            skip();
            return subgraph();
        }
        if (keyword === "end") {
            const closed = open.pop() ?? bad('"end" without a subgraph.');
            // As in Mermaid, the first subgraph to close keeps a node, so an inner one wins over its parent.
            for (const id of closed.members)
                nodes.get(id).subgraph ??= closed.id;
            skip();
            if (pos < line.length && line[pos] !== ";")
                bad('Unexpected text after "end".');
            return;
        }
        skip();
        if (/^(?:[-=~<]|\.-)/.test(line.slice(pos, pos + 2)))
            bad(`"${keyword}" cannot be a node id.`);
        const text = rest();
        if (keyword === "accDescr" && text.startsWith("{") && !text.endsWith("}")) {
            fail("UNSUPPORTED_SYNTAX", "A multi-line accDescr block is not read.");
        }
        graph.ignored.push(line.slice(start, pos).trim());
    };
    const header = () => {
        const found = match(/(?:flowchart-elk|flowchart|graph)(?:[ \t]+(TB|TD|BT|RL|LR))?[ \t]*(?=;|$)/y);
        if (!found) {
            if (/^(flowchart|graph)\b/.test(line.slice(pos)))
                bad("The flowchart header is not valid.");
            fail("UNSUPPORTED_DIAGRAM", "Only Mermaid flowcharts (flowchart or graph) are supported.");
        }
        if (found[1])
            graph.direction = found[1];
        headerSeen = true;
    };
    // Frontmatter: only the title is interpreted.
    const first = lines.findIndex((l) => l.trim() !== "");
    if (first >= 0 && lines[first].trim() === "---") {
        const end = lines.findIndex((l, i) => i > first && l.trim() === "---");
        row = first;
        if (end < 0)
            bad("The frontmatter is not closed.");
        for (const entry of lines.slice(first + 1, end)) {
            const title = /^title:([^]*)$/.exec(entry);
            if (title) {
                const value = clean(title[1]).replace(/^(["'])([^]*)\1$/, "$2");
                if (value)
                    graph.title = value;
            }
            else if (entry.trim())
                graph.ignored.push(entry.trim());
        }
        row = end + 1;
    }
    for (; row < lines.length; row++) {
        line = lines[row].trim();
        pos = 0;
        if (line.startsWith("%%{")) {
            const from = row;
            let directive = line;
            while (!directive.endsWith("}%%") && row + 1 < lines.length)
                directive += " " + lines[++row].trim();
            if (!directive.endsWith("}%%")) {
                row = from;
                bad("A %%{ }%% directive is not closed.");
            }
            graph.ignored.push(directive);
            continue;
        }
        if (line.startsWith("%%"))
            continue;
        while ((match(SEPARATORS), pos < line.length)) {
            if (headerSeen)
                statement();
            else
                header();
        }
    }
    const unclosed = open.at(-1);
    if (unclosed) {
        row = unclosed.line;
        bad('A subgraph has no "end".');
    }
    const groups = new Set(graph.subgraphs.map((s) => s.id));
    const clash = graph.nodes.find((n) => groups.has(n.id));
    if (clash) {
        throw new Failure({ code: "UNSUPPORTED_SYNTAX", message: "A link to or from a subgraph is not read." });
    }
    return graph;
}
