# desktop

Run and drive one desktop app for a test or an automation (story K14). The `desktop` skill says which path fits
which app (Playwright's `_electron`, `tauri-driver`, or `desk`); `bin/desk` launches the app, reads its window,
clicks, presses keys and types in it, captures that window and stops it. Claude Code puts a plugin's `bin/` on the
Bash tool's `PATH` while the plugin is enabled.

| Command | Does |
|---|---|
| `desk check [--ask]` | the OS, the tools, and on macOS whether Screen Recording and Accessibility are granted; exits non-zero when something is missing, naming the System Settings → Privacy & Security pane the owner turns on. `--ask` also shows macOS's own prompt for each missing one and opens its pane |
| `desk launch -- <cmd>` | starts the command and records its pid; refuses while an app is still running |
| `desk wait [--timeout S]` | waits (30 s by default) for a window of that pid or its children |
| `desk tree` | the window's elements, one line each: role, title, x, y, w, h (relative to the window) |
| `desk click <x> <y>` | a click at x, y inside the window; refused outside it |
| `desk key <keys>` | modifiers from `cmd`, `ctrl`, `alt`, `shift`, `fn` and one key, e.g. `cmd+shift+c`, `return` |
| `desk type <text>` | types the text; refuses control characters and text that looks like a key or token |
| `desk shot [--name N]` | that window only, by id, into `.ade/evidence/<UTC date>/<HHMMSS>-<N>.png` and `.txt` (what, when, command, app), as `ade shot` lays it out; never replaces a shot |
| `desk stop` | ends the launched app and its children, and clears the session |

**Only the launched app.** Every `click`, `key` and `type` raises the launched app's window and confirms that app is
in front before acting, and refuses otherwise, or when the launched pid has ended. A pid is the launched app only
while its start time matches the one recorded at launch, so a reused pid is never driven or stopped. The launched
app's descendants count as the app: whatever it starts, such as a browser `xdg-open` opens, can be driven and is ended by
`desk stop`, so launch only the app under test. A click also checks that the window under the point is the app's (a
floating panel or notification of another app is refused); on Linux a window manager's frame can make that check refuse
a click that would have landed, which is the safe way to be wrong.

**Backends** (by `uname`; `DESK_OS=mac|linux` overrides it, for the tests). macOS: `screencapture -l <window id>`,
`osascript` (JavaScript for Automation, given only numbers, never text), `cliclick`. Linux: `xdotool`, ImageMagick's
`import -window <id>` (or `scrot -u`), `xvfb-run` when there is no display, AT-SPI for the tree when present. Windows:
not supported yet.

**Session file.** Inside a git repository: `<repo>/.ade/desk/session` (with the app's output in `app.log`), a folder
git ignores (`desk` writes its `.gitignore`). Outside one: `$TMPDIR/desk-<uid>/session`. It holds the pid, its start
time and the command, is read as `key=value` lines and never run, and a file that is not `desk`'s is refused: a link,
a file someone else owns or others can write, pid 1, or a pid of another user. `desk` never writes through a link in
`.ade/desk/` or `.ade/evidence/` (a planted one is removed or refused), and refuses a launch command that holds a key.

**macOS permissions.** The app the agent runs in (its terminal or editor) needs Screen Recording (for `desk shot`) and
Accessibility (for `tree`, `click`, `key`, `type`). Without Accessibility macOS drops the input while `cliclick` still
exits 0, so `desk` checks first and refuses (exit 1); a `cliclick` warning or failure is a failure too. Only the owner
turns them on: `desk check` says which, and `desk check --ask` asks, through macOS's own prompts
(`CGRequestScreenCaptureAccess`, `AXIsProcessTrustedWithOptions` with the prompt option) and by opening the
Privacy & Security pane; the owner turns the app on, then must quit and reopen it. `desk` never changes the settings
itself.

**Clicks and overlays.** On macOS the Dock keeps a full-display window at layer 20 over every app, which clicks pass
through; the check of the window under the point skips that one window, once (the Dock's own, from
`/System/Library/CoreServices/Dock.app`, at layer 20, covering a whole display) and nothing else, so the menu bar,
Notification Center, the Dock's own bar, a second such window, a window with alpha 0 and any other app's window still
refuse the click. Don't open Mission Control while desk drives an app: its clicks may land there.

**Apps in /System/Applications.** Since Ventura, macOS lets only launchd start the apps in `/System/Applications`
(TextEdit, Calculator); started directly they are killed at once (SIGKILL, exit 137), with or without `desk`. `desk
launch` says so. `desk` drives apps you build or install elsewhere.

**Secrets.** `desk type` refuses text holding a key shape from ade-brain's `bin/paste-guard` (its `KEYS` list; this
repo has no list of its own, so the shapes are copied unchanged and change only with it).

## Permissions

A plugin cannot grant permissions, so add this to the project's `.claude/settings.json`. Every `desk` command asks:
it acts in an app on the owner's computer and captures its screen.

```json
{
  "permissions": {
    "ask": ["Bash(desk *)"]
  }
}
```
