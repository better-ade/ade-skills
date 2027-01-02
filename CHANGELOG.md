# Changelog

## 0.15.0

- `diagram` plugin 0.1.0 (K20): a `spec-diagram` skill and command that turn a Mermaid flowchart file (`.mmd`,
  `.mermaid`) into `<name>.spec-prompt.md` beside it, never replacing a file. The converter is ade-diagram v0.3.0's,
  shipped inside the plugin without its drawing canvas: offline, no model, nothing installed. It offers `bmad-spec` and
  does not start it. Unchanged: the `ade` plugin with its `shot` skill, the `desktop` plugin (K14, K14b), the
  `elevenlabs` plugin (K16), the `fishaudio` plugin (K15), the connector plugins `clickup`, `jira`, `linear`, `orgo` and
  `google-drive`, and the `guard` plugin with its recipes (ready `clickup`, `jira`, `linear` and `google-drive`; held
  `github`, `gmail`, `slack`, `discord`, `outlook` and `teams`).

## 0.14.1

- `fishaudio` plugin 0.1.1: the ask-first hook works under macOS's own bash 3.2. An apostrophe in a comment stopped that
  bash from reading the script, so the hook failed and blocked every Fish Audio call. What it asks about, refuses and
  lets through is unchanged. `tests/fishaudio.sh` now also runs the hook under `/bin/bash`. Unchanged: the `elevenlabs`
  plugin (K16), the `ade` plugin with its `shot` skill, the `desktop` plugin (K14, K14b), the connector plugins
  `clickup`, `jira`, `linear`, `orgo` and `google-drive`, and the `guard` plugin with its recipes (ready `clickup`,
  `jira`, `linear` and `google-drive`; held `github`, `gmail`, `slack`, `discord`, `outlook` and `teams`).

## 0.14.0

- `elevenlabs` plugin 0.1.0 (K16): ElevenLabs' own hosted MCP server (`https://api.elevenlabs.io/v1/mcp`), an
  `elevenlabs` skill and its own ask-first hook (Orgo's, with no named sets). The owner signs in through `/mcp` and
  picks the workspace; no API key, and ElevenLabs' deprecated local server is not used. ElevenLabs publishes no tool
  names, so the read list is empty on purpose: every tool asks, reads too, or is refused when prompts are switched off,
  and the question says "it may spend ElevenLabs credits or change something there, a live agent included" (an agent
  update goes live at once). Story K16b fills the read list from the names a signed-in server shows. No guard recipe:
  `tests/recipes.sh` lists `elevenlabs` with `orgo` and `fishaudio`. The README's `ade skills add` paragraph names
  every plugin the v0.11.0 pin lacks (`fishaudio`, `elevenlabs`, `desktop`), checked by `tests/elevenlabs.sh`.
  Unchanged: the `fishaudio` plugin (K15, released in 0.13.0), the `ade` plugin with its `shot` skill, the
  `desktop` plugin (K14, K14b), the connector plugins `clickup`, `jira`, `linear`, `orgo` and `google-drive`, and the
  `guard` plugin with its recipes (ready `clickup`, `jira`, `linear` and `google-drive`; held `github`, `gmail`,
  `slack`, `discord`, `outlook` and `teams`).

## 0.13.0

- `fishaudio` plugin 0.1.0 (K15): Fish Audio's own hosted MCP server (`https://api.fish.audio/mcp`), a `fishaudio`
  skill and its own ask-first hook (Orgo's, with Fish Audio's sets). The owner signs in through `/mcp` and picks the
  team; no API key, and the hub's `fishaudio` key (K4) is not used. The 26 tools Fish Audio marks read-only that read
  as reads need no extra question; every other tool asks, or is refused when prompts are switched off. The question
  says "it spends Fish Audio credits" for the 10 tools Fish Audio marks as charging, gives `text_to_speech`'s text
  size in UTF-8 bytes (1 credit each, never the text), and for `create_voice_clone` says to use only a voice you have
  the right to use. No guard recipe: `tests/recipes.sh` lists `fishaudio` with `orgo` as a plugin with none, and
  `tests/desktop.sh` finds K14b's 0.12.1 entry wherever it sits. Unchanged: the `ade` plugin with its `shot` skill,
  the `desktop` plugin (K14, K14b), the connector plugins `clickup`, `jira`, `linear`, `orgo` and `google-drive`, and
  the `guard` plugin with its recipes (ready `clickup`, `jira`, `linear` and `google-drive`; held `github`, `gmail`,
  `slack`, `discord`, `outlook` and `teams`).

## 0.12.1

- `desktop` plugin 0.1.1 (K14b, the K14 fixes from a real run on macOS 26): a click is no longer always refused on
  macOS (the Dock's full-display overlay at layer 20 is passed over; the menu bar, Notification Center and any other
  app's window still refuse it). `tree`, `click`, `key` and `type` check Accessibility first and refuse with exit 1
  without it, and a `cliclick` warning or failure is a failure, so no input is reported sent when macOS dropped it; an
  empty tree is a failure. `desk check --ask` shows macOS's own Screen Recording and Accessibility prompts and opens
  their Privacy & Security panes; the owner clicks, `desk` changes nothing. `desk launch` explains an app killed at once
  on macOS (exit 137: only launchd may start apps in `/System/Applications`). The skill runs the ask, then stops and
  waits for the owner. Unchanged: the `ade` plugin with its `shot` skill, the connector plugins `clickup`, `jira`,
  `linear`, `orgo` and `google-drive`, and the `guard` plugin with its recipes (ready `clickup`, `jira`, `linear` and
  `google-drive`; held `github`, `gmail`, `slack`, `discord`, `outlook` and `teams`).

## 0.12.0

- `desktop` plugin 0.1.0 (K14): a `desktop` skill and its `bin/desk` script, so agents run and drive one desktop app
  for a test or an automation: `desk check` (the OS, the tools, and on macOS Screen Recording and Accessibility, naming
  the System Settings → Privacy & Security pane the owner turns on), `launch -- <cmd>`, `wait`, `tree` (role, title,
  x, y, w, h), `click`, `key`, `type`, `shot` (that window only, into `.ade/evidence/` as `ade shot` lays it out) and
  `stop`. Every action raises the launched app's window and confirms it is in front, and refuses when no app was
  launched, it has ended or its pid was reused; `type` and `launch` refuse text with a key shape (ade-brain's
  paste-guard list). A click checks the window under the point is the app's, on macOS and Linux. A planted session
  file (a link, another owner's, writable by others, pid 1, another user's pid) is refused, and `desk` never writes
  through a link in `.ade/desk/` or `.ade/evidence/`.
  The skill names the best path per app type (Electron, Tauri and webviews, native, CLI or TUI). The README's
  permission block asks for `Bash(desk *)`. macOS and Linux; Windows not yet. Unchanged: the `ade` plugin with its `shot` skill, the connector plugins
  `clickup`, `jira`, `linear`, `orgo` and `google-drive`, and the `guard` plugin with its recipes (ready `clickup`,
  `jira`, `linear` and `google-drive`; held `github`, `gmail`, `slack`, `discord`, `outlook` and `teams`).

## 0.11.0

- `ade` plugin 0.2.0 (K11): a `shot` skill, so agents take screenshots as proof with `ade shot` (ade-cli A20): a page
  or a local build through the hub's headless Chromium, a focus agent's tab with keys hidden, or the whole screen. The
  whole screen and `--tg` (send to Telegram) ask first; `--yes-screen` only after the user's yes. The README's
  permission block asks for `Bash(ade shot*)`. The `ade` plugin is the one `ade claude` enables in every hub, so the
  skill is on by default. Unchanged: the connector plugins `clickup`, `jira`, `linear` and `google-drive`, and the
  `guard` plugin with its recipes (ready `clickup`, `jira`, `linear` and `google-drive`; held `github`, `gmail`,
  `slack`, `discord`, `outlook` and `teams`).

## 0.10.0

- `google-drive` plugin 0.1.0 (K9): a skill for the claude.ai Google Drive connector the person already has (tools
  `mcp__claude_ai_Google_Drive__…`), with no server, credential or hook of its own, and a ready recipe for it
  (tier 2, `claude-ai`, connector `Google_Drive`): nine reads need no question where `.ade/connectors.json` names
  `google-drive`; `create_file`, `update_file`, `copy_file`, `share_file`, `trash_file`, `request_access` and any other
  tool of the connector ask, or are refused when prompts are switched off. `guard` plugin 0.3.0 carries the recipe and
  its hook matcher (`hooks/hooks.json` regenerated by `make-hooks.sh`). The other recipes are unchanged: ready
  `clickup`, `jira` and `linear`; held `github`, `gmail`, `slack`, `discord`, `outlook` and `teams`. The connector's host and
  pages are not confirmed (docs/connectors.md, "Recipes (K5)"); the recipe's `job` is `files`, a job format 1 gains
  here (ade-cli accepts it from the release that pins this one).

## 0.9.0

- The guard (K6), to the contract's amendment 1: `guard` plugin 0.2.0 adds one `PreToolUse` hook (`hooks/guard.sh`
  with its python3 helper `hooks/guard.py`, run through `bash`, `onFailure: "block"`) on `Bash` and on every prefix of
  a `ready` recipe. `hooks/hooks.json` is generated from the recipes by `scripts/make-hooks.sh`; every recipe is
  checked by `check-recipe.sh`'s own rules on every call. In a folder whose `.ade/connectors.json` names a ready
  service, its reads need no question and every other tool asks (or is refused in `bypassPermissions`); where the
  record does not name it, its tools ask, reads included. A `held` recipe (`slack`, `discord`, `outlook`, `teams`, and
  `github` and `gmail` until K7) causes no decision. Where a ready `cli` recipe is named, `gh` and `git` pass only as
  one plain command matching an entry's words, listed flags and arguments (`clickup`, `jira` and `linear` are
  unaffected by that rule); `gh api` asks; the `deny` runs (`gh auth token`, `gh auth status -t`, `--show-token`,
  `git credential fill`, `gh auth git-credential`, `gh config get oauth_token`, git's `credential-<helper> get` for
  eight helpers) are refused in every mode and folder, also when a shell on the line reads them from quoted text
  (`sh -c '...'`, `eval`, a here-document into `sh`), when a variable holds them, or when a glob or a brace can become
  the missing word (`gh auth t*`); a mention of one inside other quotes or a here-document asks; names are compared in
  any case, an unquoted expansion splits words, and a shell command that touches git's or gh's configuration or
  stored-credentials files counts as naming them; a positional that is a path outside the project folder (or starts with `~`) makes a free
  command ask. The hook has a 10 s timeout. `check-recipe.sh`'s folder mode now finds the hook files in an
  installed copy's own `hooks/` folder (it refused every ready recipe outside the repository layout). The shipped
  plugins' own hooks are unchanged. Anything the guard cannot read asks. `tests/guard.sh` checks it with a 407-row command table; `docs/connectors.md`, "The
  guard (K6)", says what it does not see.

## 0.8.0

- Connector recipes (K5): `guard` plugin 0.1.0 carries one recipe per service in `plugins/guard/connectors/`, format 1
  of `.ade/context/connectors.md` (amendment 1), for `ade connect` and the guard (its hook is story K6; K5 and K6 are
  released together). Ready with the guard's hook: `clickup`, `jira`, `linear` (tier 0, read lists equal to each
  plugin's `read-tools.txt`). Held: `github` and `gmail` (tier 2, until the guard's hook and their skills ship; `github`
  lists the `gh` and `git` commands that need no question, each with its own flags), `slack` (tier 1), `discord`
  (tier 3), `outlook` and `teams` (tier 4). `plugins/guard/scripts/check-recipe.sh` checks one recipe or the folder;
  `tests/recipes.sh` checks them all. Each release attaches every recipe as `connector-<service>.json`, hashed in
  `release.json`.

## 0.7.0

- `orgo` plugin 0.1.0 (K8): Orgo's own hosted MCP server for cloud computers (`https://www.orgo.ai/mcp`, http, signed
  in through `/mcp`; no API key, no local server), built as `clickup`, `jira` and `linear` are: a skill and a
  `PreToolUse` hook that asks before any tool of that server not on the plugin's read list (nine reads: workspaces,
  a computer, its screens, a screenshot, the file list) and refuses it in `bypassPermissions` mode. Orgo's two
  additions: the question says that Orgo bills a computer by the hour while it runs when a tool creates or starts
  one, and for the bash and Python tools it ends with the command's first line, cleaned of control characters and cut
  to 200 characters. A second skill, `install-ade`, installs ADE on an Orgo computer through that server with
  ade-cli's public installer (the tagged release) and leaves `ade setup` and every sign-in to the person.
  `docs/connectors.md` records the server and what is not confirmed; `tests/orgo.sh` checks it.

## 0.6.0

- Connector plugins (K1), each 0.1.0, one per service, each with the vendor's own hosted MCP server, a skill and a
  `PreToolUse` hook (run through `bash`, `onFailure: "block"`, Claude Code 2.1.295 or later) that asks before any tool
  of that server not on the plugin's read list, and refuses it in `bypassPermissions` mode: `clickup`
  (`https://mcp.clickup.com/mcp`), `jira` (Atlassian's Rovo MCP server, `https://mcp.atlassian.com/v2/mcp`) and
  `linear` (`https://mcp.linear.app/mcp`). The owner signs in through `/mcp`; nothing here holds a credential.
  `docs/connectors.md` records each server, the hook's contract and its limits; `tests/connectors.sh` checks them.
  GitHub moved to story K1b after review.
- `browser` plugin 0.2.0: the `browse` skill defers to an ADE hub folder's own `playwright` MCP server
  (`<hub>/bin/browser run <folder>`) when the folder has one, and describes server profile mode (isolated by default,
  a per-folder profile the owner turns on and signs in to; the owner's word over Telegram on a server).

## 0.5.0

- `fde` plugin 0.2.0, part 2 (F1b): `design-doc` (wraps `bmad-architecture`), `workflow` (current and future Mermaid
  maps with step tables), `status-report` (from the folder's tickets and journal only) and `handover`; design and
  handover templates keep secrets to names and locations.
- The four delivery skills carry F1a's hardened rules: exact export bullet (approved destinations only), provider,
  slug, folder and quoting lines, and the isolation line.

## 0.4.0

- `fde` plugin, part 1 (F1a): `discovery` writes `docs/customer/constraints.md`; `proposal`, `sow` and
  `change-request` draft from it with every price, date and legal term left as a `[[TO FILL: ...]]` blank.
- `tests/fde.sh`: constraints first, no price, date or duration in the commercial templates, blanks in Pricing,
  Timeline and Terms, SOW acceptance criteria, ask-first rules; `tests/meta.sh` tests its leak patterns.
- Review hardening: wider leak patterns (symbols, codes after numbers, word durations, quarters, payment terms,
  slash and month-name dates), legal keywords outside blanks, Pricing, Terms and Change process hold only blanks,
  constraints-first as the first line, exact Ask first bullets, the provider rule, `## Approved tools and
  destinations`, gitleaks on `constraints.md`; a fifth convention line (read only inside the named folder) for every
  document plugin (`notes` 0.1.1 carries it). `tests/meta.sh` has a negative case for each.

## 0.3.0

- `notes` plugin (N1): `meeting-notes`, `summarize`, `action-items`, `digest`, `capture`, writing into the named folder.
- `docs/conventions.md`: the shared rules for document plugins (folder, approved providers, templates, the four lines).
- Checks: `tests/validate.sh` validates every plugin `marketplace.json` lists and fails when `claude` is missing;
  `tests/docs.sh` checks document plugins; `tests/meta.sh` tests both on fixtures.

## 0.2.0

- `ade` plugin (P1): `/ade:status`, `/ade:work`, `/ade:dispatch`, `/ade:notify`, `/ade:agent-add`, `/ade:skills-add`,
  `/ade:doctor`, the `ade` skill, and the permission block for the project's settings; `tests/ade.sh` checks them.

## 0.1.0

- First slice: marketplace, plugin template, git and browser plugins, checks.
