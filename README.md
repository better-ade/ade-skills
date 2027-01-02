# ade-skills

Predefined skills and MCP servers for ADE developers, as a Claude Code plugin marketplace. Developers add more by pull
request. Roles live in [ade-method](https://github.com/better-ade/ade-method) and
[ade-agent-registry](https://github.com/better-ade/ade-agent-registry); this repo is what those roles can *do*.

Where it fits: [ade](https://github.com/better-ade/ade-cli) is the command, [ade-brain](https://github.com/better-ade/ade-brain)
the hub, [ade-method](https://github.com/better-ade/ade-method) the rules, ade-skills (this repo) the skills,
[ade-secrets](https://github.com/better-ade/ade-secrets) the keys, [ade-terminal](https://github.com/better-ade/ade-terminal)
the desktop app, and [ade-computer](https://github.com/better-ade/ade-computer) an isolated desktop to run it in. More
at [ade.ardata.tech](https://ade.ardata.tech/).

| Plugin | What it gives an agent |
|---|---|
| `git` | Branch, commit and PR conventions: commit as the user, no AI attribution, verify before pushing, ask before push or merge |
| `browser` | Claude in Chrome for signed-in tools, Playwright MCP (headless, isolated) for public pages and tests; read-only by default |
| `ade` | Slash commands for the `ade` CLI (status, work, dispatch, notify, specialists, plugins) and the `shot` skill (screenshots as proof); risky ones ask the owner |
| `notes` | Meeting notes, summaries, action items, digests and captures in the named hub folder, each point with its source |
| `fde` | Forward deployed engineering documents (discovery, proposal, SOW, change request, design doc, workflow, status report, handover) from the customer's constraints; prices, dates and terms left blank |
| `clickup` | ClickUp's own hosted MCP server; the owner signs in through `/mcp`; a hook asks before any tool not on its read list |
| `jira` | Atlassian's own hosted MCP server (Rovo MCP, v2) for Jira; the owner signs in through `/mcp`; a hook asks before any tool not on its read list |
| `linear` | Linear's own hosted MCP server; the owner signs in through `/mcp`; a hook asks before any tool not on its read list |
| `orgo` | Orgo's own hosted MCP server for cloud computers; the owner signs in through `/mcp` and chooses the workspace; a hook asks before any tool not on its read list, says when a computer will be billed by the hour, and shows a command before it runs. Also: install ADE on an Orgo computer: ask your main agent |
| `fishaudio` | Fish Audio's own hosted MCP server (voices, speech, transcripts, sound, images, video, Story Studio); the owner signs in through `/mcp` and picks the team; a hook asks before any tool not on its read list and says when it spends credits |
| `elevenlabs` | ElevenLabs' own hosted MCP server (speech, transcripts, sound effects, music, images, video, voice design, flows, voice agents); the owner signs in through `/mcp` and picks the workspace; a hook asks before every tool, reads too until its read list is filled, and says it may spend credits or change a live agent |
| `google-drive` | The claude.ai Google Drive connector you already have, no server of its own: search and read files; with the guard on, creating, updating, copying, sharing, trashing and requesting access ask each time |
| `desktop` | Run and drive one desktop app for a test or an automation with `desk`: launch, read its window, click, key, type, capture that window as proof, stop; only the app it launched, every command asks |
| `diagram` | Draft a spec from a Mermaid flowchart file with `spec-diagram` (ade-diagram v0.3.0, shipped inside; offline, no model; needs Node 20 or later): `<name>.spec-prompt.md` beside the diagram, never replacing a file |
| `guard` | The connector recipes (`plugins/guard/connectors/<service>.json`) that the guard reads, and that `ade connect` reads (ade-cli story A16); and the guard's hook over their tools and `gh` and `git` (story K6; docs/connectors.md, "The guard (K6)") |

## Install

```
/plugin marketplace add better-ade/ade-skills
/plugin install git@ade-skills
/plugin install browser@ade-skills
/plugin install ade@ade-skills
/plugin install notes@ade-skills
/plugin install fde@ade-skills
/plugin install clickup@ade-skills
/plugin install jira@ade-skills
/plugin install linear@ade-skills
/plugin install orgo@ade-skills
/plugin install fishaudio@ade-skills
/plugin install elevenlabs@ade-skills
/plugin install google-drive@ade-skills
/plugin install desktop@ade-skills
/plugin install diagram@ade-skills
/plugin install guard@ade-skills
```

Or, in a project, `ade skills add <plugin>` ([ade-cli](https://github.com/better-ade/ade-cli)) adds the marketplace
once and installs the plugin at project scope. It checks the name against this repo at the tag it pins (ade 0.2.18: v0.11.0,
which has every plugin above but `fishaudio`, `elevenlabs`, `desktop` and `diagram`; ade 0.2.25, the latest, still pins v0.11.0). For a plugin the
pin lacks, name a tag that has it: `ADE_SKILLS_REF=<tag> ade skills add desktop`, such as v0.14.1, the latest release. `diagram` is
not in a release yet.

The connector plugins (`clickup`, `jira`, `linear`, `orgo`, `fishaudio`, `elevenlabs`) hold no credential: each owner
signs in themselves through `/mcp`. [docs/connectors.md](docs/connectors.md) gives each server's address, sign-in,
sign-out, revocation and reach.

Orgo: sign in through `/mcp`, choose the workspace; agents can read freely, and ask before creating computers, running
commands or controlling a desktop. Orgo bills a computer by the hour while it runs. To revoke access, open Orgo's
Settings, Security, Connected AI apps, and disconnect it.
Each connector, shipped or held, has a recipe in `plugins/guard/connectors/`: how it is signed in to, its tier and its
read tools (`clickup`, `jira`, `linear`, `github`, `gmail`, `google-drive`, `slack`, `discord`, `outlook`, `teams`; see
[docs/connectors.md](docs/connectors.md), "Recipes (K5)").

A project can offer them to teammates in its committed `.claude/settings.json` (`extraKnownMarketplaces`,
`enabledPlugins`); each teammate still installs them on their own machine.

## Add a plugin

1. Copy `plugins/_template/` to `plugins/<name>/`, fill in `plugin.json` (name, description, version) and the skill.
2. Every skill has a `## Ask first` section: each action that sends, publishes, buys, deletes or changes something
   outside the repo, and that the agent asks before it.
3. A plugin that writes documents follows [docs/conventions.md](docs/conventions.md) and has the `document` keyword.
4. MCP servers: pin the package version. No secrets in this repo: remote servers sign in with OAuth; a server that
   needs a key gets it from the hub's Keychain (`bin/secret`), never from a value written here.
5. Add the plugin to `.claude-plugin/marketplace.json` (no version there), bump `version` in `plugin.json` on every
   change, run `bash tests/run.sh`, open a pull request.

## Verification

`bash tests/run.sh`: manifests and names, a version in one place, `## Ask first` in every skill, pinned MCP packages,
`claude plugin validate` on every plugin the marketplace lists (fails if `claude` is missing), the document-plugin
conventions in [docs/conventions.md](docs/conventions.md), the connector checks (`tests/connectors.sh`: vendor servers
only, no secret, the ask-first hook run on sample tool names), the Orgo connector's checks (`tests/orgo.sh`: the remote
server only, its read list, the hook's question run on made-up and hostile tool input), the Fish Audio connector's
checks (`tests/fishaudio.sh`: the same, and the credits line and the text's byte count in the question), the
ElevenLabs connector's checks (`tests/elevenlabs.sh`: the remote server only, its empty read list, every tool's
question with the credits-and-live-agent line, hostile input), the connector recipes (`tests/recipes.sh`), the guard's
hook (`tests/guard.sh`), the desktop plugin's `desk` against stubbed OS tools (`tests/desktop.sh`), the diagram plugin's
`spec-diagram` on sample and hostile diagrams, with its vendored converter pinned (`tests/diagram.sh`), and a gitleaks scan.
