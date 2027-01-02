/**
 * The stable contract every surface calls. See docs/surfaces.md.
 * Pure and deterministic: no network, filesystem, clock, DOM or model.
 */
import { parseMermaid } from "./mermaid.js";
import { Failure, LIMITS } from "./model.js";
import { render } from "./render.js";
export { LIMITS };
/** Bumped when the shape of `convert`'s input or result changes incompatibly. */
export const CONTRACT_VERSION = 1;
function utf8Length(text) {
    let bytes = 0;
    for (const c of text) {
        const n = c.codePointAt(0);
        bytes += n < 0x80 ? 1 : n < 0x800 ? 2 : n < 0x10000 ? 3 : 4;
    }
    return bytes;
}
function read(source) {
    if (source.length > LIMITS.bytes || utf8Length(source) > LIMITS.bytes) {
        throw new Failure({ code: "TOO_LARGE", message: `The diagram is over ${LIMITS.bytes} bytes.` });
    }
    // Blank lines and comments only.
    if (source.split(/\r\n|\r|\n/).every((l) => /^\s*(%%(?!\{)[^]*)?$/.test(l))) {
        throw new Failure({ code: "EMPTY_INPUT", message: "The diagram is empty." });
    }
    return parseMermaid(source);
}
function guard(run) {
    try {
        return run();
    }
    catch (e) {
        if (e instanceof Failure)
            return { error: e.detail };
        throw e;
    }
}
export function parse(source) {
    return guard(() => ({ graph: read(source) }));
}
export function convert(source) {
    return guard(() => {
        const graph = read(source);
        if (graph.nodes.length === 0)
            throw new Failure({ code: "EMPTY_INPUT", message: "The diagram has no nodes." });
        return { prompt: render(graph) };
    });
}
