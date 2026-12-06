# K16: the ElevenLabs connector

Status: **Approved (2026-12-06)** by the owner: "add elevenlabs and fishaudio mcp", then, shown this story, "yes k15 k16".

Risk: **high** (an account that spends credits; voice design; agent changes that go live at once). Review: the
build's thorough review plus one adversarial pass, on the stronger model; at most one fix round. Verification:
`bash tests/run.sh`, run by the reviewer. Built after K15, on top of it (same README, marketplace and CHANGELOG lines).

## Goal
One plugin, `elevenlabs`, that adds ElevenLabs' **own hosted MCP server** (`https://api.elevenlabs.io/v1/mcp`), a
skill, and a hook that asks before **every** tool. The owner signs in through `/mcp` in the browser. No API key.

## Decisions (coordinator defaults; the owner can change any)
- **The hosted server only.** ElevenLabs: OAuth, "No API keys are copied into the client". Its local server
  (`elevenlabs-mcp`, `ELEVENLABS_API_KEY`) is deprecated and its repository archived (changelog, 2026-08-22).
- **An empty read list: every tool asks, reads too.** ElevenLabs publishes no tool names, only kinds (creative:
  images, video, speech, transcription, sound effects, music, voice design, flows, brand kits; agents: create, update,
  list, inspect, duplicate, delete, and their tools, knowledge base, tests, branches, deployments). A guessed name is
  not a read list. The cost: a question on each call until **K16b** fills the list from the names the owner check
  writes down.
- **One question for all.** "it may spend ElevenLabs credits or change something there, a live agent included":
  ElevenLabs says generating spends credits and an agent update "publishes the change directly".
- **The global address.** The EU, India and Singapore addresses (data residency) are named in the docs, not used.
- **Its own hook file**, Orgo's hook with no named sets.

## The change
### 1. `plugins/elevenlabs/.mcp.json` (new)
`plugins/orgo/.mcp.json:3`
```
    "orgo": { "type": "http", "url": "https://www.orgo.ai/mcp" }
```
```diff
-    "orgo": { "type": "http", "url": "https://www.orgo.ai/mcp" }
+    "elevenlabs": { "type": "http", "url": "https://api.elevenlabs.io/v1/mcp" }
```

### 2. `plugins/elevenlabs/.claude-plugin/plugin.json` and `hooks/hooks.json` (new)
As K15 items 2 and 3, with `elevenlabs`; prefix `mcp__plugin_elevenlabs_elevenlabs__`. Description: "ElevenLabs
through ElevenLabs' own hosted MCP server: every tool asks, reads too until its read list is filled from a signed-in
server, or is refused when prompts are switched off."

### 3. `plugins/elevenlabs/hooks/ask-unless-read.sh` (new)
`plugins/orgo/hooks/ask-unless-read.sh:17-20,44-51`
```
RUNS = {"orgo_create_computer", ... }
COSTS = {"orgo_resize_computer", "orgo_extend_computer"}
COMMANDS = {"orgo_execute_bash": ("command", "Command"), "orgo_execute_python": ("code", "Code")}
...
if tool in RUNS:
    why += "; it creates or starts a computer, and Orgo bills the computer by the hour while it runs"
elif tool in COSTS:
...
else:
    why += ", so it may change something on Orgo"
```
```diff
-RUNS = {"orgo_create_computer", ... }
-COSTS = {"orgo_resize_computer", "orgo_extend_computer"}
-COMMANDS = {"orgo_execute_bash": ("command", "Command"), "orgo_execute_python": ("code", "Code")}
 ...
-if tool in RUNS:
-    ...
-else:
-    why += ", so it may change something on Orgo"
+why += ", so it may spend ElevenLabs credits or change something there, a live agent included"
```
Lines 58-70 (the command) go. The rest is Orgo's.

### 4. `plugins/elevenlabs/hooks/read-tools.txt` (new): comments only
```diff
+# ElevenLabs MCP server tools that read and change nothing (story K16). Empty on purpose: ElevenLabs publishes no tool
+# names (elevenlabs.io/docs/eleven-api/resources/mcp-server, read 2026-12-06), so every tool asks. Story K16b fills
+# this list from the names a signed-in server shows (the owner check in docs/connectors.md). One name per line, exact.
```

### 5. `plugins/elevenlabs/skills/elevenlabs/SKILL.md` (new): K15's skill, ElevenLabs' facts
```diff
+---
+name: elevenlabs
+description: With the owner's yes, make speech, transcripts, sound effects, music, images and video, design voices and manage ElevenLabs voice agents through ElevenLabs' own MCP server. Use when the owner asks for ElevenLabs work.
+---
+...
+- **It costs credits.** Generating anything spends credits. Say so before you ask.
+- **An agent change is live at once.** ElevenLabs publishes an agent update directly, not as a draft: read the agent
+  first, show the change, then ask.
+...
+## Ask first
+- Generating speech, a transcript, a sound effect, music, an image or a video: ask first and say it spends credits.
+- Designing or cloning a voice: ask first, name the recording, confirm the owner's right to it.
+- Creating, updating, duplicating or deleting an agent, its tools, knowledge base, tests, branches or deployments:
+  ask first, name the agent, say it goes live at once (a delete: what is lost).
+- Every tool of this server asks until its read list is filled; that question is the owner's.
```
(The Rules section is K15's, with ElevenLabs' names.)

### 6. Marketplace, tests, docs
`.claude-plugin/marketplace.json`: after K15's line, `{ "name": "elevenlabs", "source": "./plugins/elevenlabs", ... }`.
`tests/run.sh:30`: `... orgo fishaudio elevenlabs recipes ...`. README: the row, `/plugin install elevenlabs@ade-skills`,
the connector list, Verification. `docs/connectors.md`: a `## elevenlabs` section after K15's (with the regional
addresses, named, not used) and owner-check step 9. CHANGELOG 0.14.0 (v0.13.0 was released with K15 before K16 merged).
`tests/recipes.sh:167`: `NO_RECIPE = {"orgo", "fishaudio", "elevenlabs"}`, and its comment names K16 (as K15 item 8).

## Acceptance criteria (`tests/elevenlabs.sh`; no network, no model calls, no ElevenLabs account)
| AC | Criterion | Test |
|---|---|---|
| 1 | Passes `claude plugin validate`; the marketplace lists it; `plugin.json` has a version | `elevenlabs_valid` |
| 2 | `.mcp.json` is exactly one server, `{"type": "http", "url": "https://api.elevenlabs.io/v1/mcp"}`; no command, env, header or key; no file names `ELEVENLABS_API_KEY`, the archived package, a key shape, an email or an id | `elevenlabs_remote_only` |
| 3 | The read list holds no name, only comments that say why and name K16b | `elevenlabs_read_list_empty` |
| 4 | Every tool asks with the credits-and-live-agent line, names that look like reads too (`list_voices`, `get_agent`); `bypassPermissions` refuses; other servers' tools get no decision; it never allows, blocks when it fails, survives a lost exec bit, a missing read list and a junk helper | `elevenlabs_hook_asks` |
| 5 | Hostile input gives one question on one line, plain ASCII JSON, at most 700 characters | `elevenlabs_hostile_input` |
| 6 | The skill has the front matter and `## Ask first` naming credits, voice design and the right to it, agent changes going live, deletes; and K15's rules | `elevenlabs_skill` |
| 7 | `docs/connectors.md` has the `elevenlabs` section and owner-check step 9 (write down every tool name `/mcp` lists, names only, for K16b); README and CHANGELOG; this story names each test | `elevenlabs_docs` |

## Owner check (needs the owner's ElevenLabs account)
`ade skills add elevenlabs`, `/mcp`, `plugin:elevenlabs:elevenlabs`, sign in. Copy the tool names `/mcp` lists into
the chat (names only). Ask to list voices: see the question (expected until K16b); decline. Sign out.

## Out of scope
K16b (the read list); a guard recipe; the regional addresses; the archived local server and any API key; the hub.

## Verification
Run by the reviewer, 2026-12-06, on commit 4108d6e (worktree clean, no other suite running): `bash tests/run.sh`,
exit 0, in 3 min 36 s. Its whole output:
```
note: guard_other_commands: the hook took 54 ms (median of 30), 376 ms at most, per shell command
desktop: ok
ok
```
gitleaks is installed, so the secret scan ran.

Review (high): the build's thorough review and one adversarial pass, by the reviewer on the stronger model.
- Tests: each AC maps to its named check in `tests/elevenlabs.sh`. 49 mutations, each applied to a copy of the commit;
  `tests/elevenlabs.sh` failed on 41. Caught: read-like names passing; a missing read list passing; bypassPermissions
  asking; plan mode refused; the credits line dropped; clean() skipped; the name cap raised; the input shown;
  unreadable input passing; other servers' tools judged; an empty name passing; an unstripped read list; an allow
  through the output whitelist; no python3, or a junk or failed helper, giving nothing or PASS; onFailure dropped; the
  matcher narrowed; a name, a commented name or a CRLF name on the read list; K16b dropped from its comments; an http,
  regional, keyed or local server; a local server named in the skill; the skill's live-agent, right-to and credits
  lines; the README pin sentence and connector list; VERSION; the CHANGELOG entry; step 9, the Read list line and the
  EU address in docs/connectors.md; the marketplace entry; a test name in this story. Not caught, none of which
  changes what ships: `ensure_ascii=False` (no hostile case has a printable non-ASCII name, so the ASCII check cannot
  fail); a case-insensitive read list, and whole comment lines read as names (no effect while the list is empty; for
  K16b); multi-line helper output let through (needs a hostile python3 on PATH); the skill's "never answer it for
  them", "a result's link is the owner's" and never-retry lines dropped.
- Hook: Orgo's with no named sets. Probed with case and lookalike prefixes, an empty name, the prefix plus a space,
  `#`, CR or BOM, a comment line as a name, duplicate keys, null, NaN and non-string modes, trailing junk, invalid
  UTF-8, deep nesting and empty stdin. Every tool of this server asks, or is refused in bypassPermissions; input it
  cannot read asks; it never allows. Only an exact name on the list passes: comments, blank lines and CRLF do not.
- Remote only: `.mcp.json` is one http server at the global address; no key, header, env, command, local server or
  regional address in the plugin. The skill tells the agent nothing that spends credits or changes an agent without
  the owner's yes.
- Docs: the address, the OAuth sign-in ("No API keys are copied into the client"), credits and retries, "publishes the
  change directly", the regional addresses, revoking from the account settings, CIMD and the restricted directory
  connector match the two ElevenLabs pages cited (read 2026-12-06). Not checked: the changelog's deprecation date.
  Left to the owner check: the tool names, the prefix, and that the sign-in accepts `/mcp`.
- Release: the CHANGELOG from `## 0.13.0` down equals v0.13.0's; the README's v0.11.0 set equals that tag's
  marketplace.
- Minor, not blocking: `tests/fishaudio.sh` now checks only that the README connector list names `fishaudio`, so no
  check keeps `clickup`, `jira`, `linear` and `orgo` in it; the skill's Ask first names no upload (ElevenLabs takes
  files from the computer or a link), nor an agent's MCP servers, procedures or issues; the hook asks for each anyway.
