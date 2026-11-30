# K14: a skill to run and drive desktop apps

Status: **Approved** (owner, 2026-11-30: "Build as drafted"; intent: "I want to provide a skill that can be use to run
desktop apps (test or automation)"). Risk: **high** (it clicks and types in apps on the owner's computer and captures
its screen: access, whatever the size). Review: the build's thorough review plus one adversarial pass, on the stronger
model; at most one fix round. Verification command: `bash tests/run.sh`.

## Today
Agents can drive web pages (`browse`: Claude in Chrome, Playwright) and take screenshots (`shot`, K11), but nothing
tells them how to launch a desktop app, click through it and show the result. In ade-terminal's CV1/CV2 an agent had
a working build and could not show it: on macOS, `screencapture` and `osascript` failed because the terminal had no
Screen Recording or Accessibility permission, Playwright drives only Electron, and Tauri has no WebDriver on macOS.

## The idea
A new plugin, `desktop`, with one skill (`desktop`) and one script (`bin/desk`), so any agent can:
1. **Check** what this machine allows (`desk check`): the OS, the tools present, and on macOS whether Screen Recording
   and Accessibility are granted. When they are missing it says exactly what the owner turns on, and where; the agent
   never changes a permission itself.
2. **Launch** the app it is testing, and only that app (`desk launch -- <command>`), and wait for its window
   (`desk wait`). Every later command targets that app's process, not whatever is in front.
3. **Read** the window before acting (`desk tree`): the accessibility tree (role, title, position), so it clicks a
   named button rather than guessing coordinates.
4. **Act** in that window (`desk click <x> <y>` relative to the window, `desk key "cmd+shift+c"`, `desk type "text"`).
   Each one brings the app to the front first, and refuses when it isn't the app that was launched.
5. **Capture** that window only (`desk shot [--name N]`), saved as a PNG with a `.txt` beside it in `.ade/evidence/`,
   the same layout `ade shot` uses, then look at it. A blank frame is a failed launch, not proof.
6. **Stop** the app it started (`desk stop`).

Which path to use, by app type (in the skill):
| App | Best path |
|---|---|
| Electron | Playwright's `_electron` (a real page API), headless under xvfb on Linux |
| Tauri, WebView2, WKWebView | `tauri-driver` / WebDriver on Linux and Windows; on macOS, `desk` (there is no WebDriver) |
| Native (AppKit, GTK, Win32) | `desk`: the accessibility tree plus clicks |
| A CLI or TUI | not this skill: run it, or tmux `send-keys` / `capture-pane` |

Backends:
- **macOS:** `screencapture -l <window id>`, `osascript` with System Events for the tree, `cliclick` for clicks and
  keys.
- **Linux:** `xdotool`, `import` (ImageMagick) or `scrot`, `xvfb-run` when there is no display; AT-SPI for the tree
  when present.
- **Windows:** later. `desk check` says "not supported yet".

## Acceptance criteria (`tests/desktop.sh`, no model calls; each tool is a stub on `PATH` that records its arguments)
| AC | Criterion |
|---|---|
| 1 | `plugins/desktop/skills/desktop/SKILL.md` has front matter `name: desktop` and a description that says desktop app, test and automation, and it holds the app-type table |
| 2 | `desk check` on macOS reports Screen Recording and Accessibility as granted or missing, and when missing names the System Settings → Privacy & Security pane to turn on; it exits non-zero when something is missing |
| 3 | `desk launch -- <cmd>` starts the command, records its pid in a session file, and `desk wait` waits for a window of that pid with a time limit, failing with a clear message after it |
| 4 | `desk click`, `key` and `type` refuse when no app was launched, or when the launched pid has ended; every call raises that pid's window first |
| 5 | `desk click x y` is relative to the window: the stub receives the window's origin plus x and y |
| 6 | `desk shot` captures the window by id (never the whole screen), and writes `<name>.png` and `<name>.txt` (what, when, which command) to `.ade/evidence/` |
| 7 | `desk tree` prints the window's elements as one line each: role, title, x, y, w, h |
| 8 | `desk type` refuses text that looks like a secret (the guard's patterns), and the skill's `## Ask first` says never to type a password, code or payment detail |
| 9 | `## Ask first` says: drive only the app you launched; ask before acting in any other app, before a whole-screen capture, and before anything that sends, buys, deletes or changes a setting |
| 10 | The plugin's README, its permission block (`Bash(desk *)` asks), and `VERSION`/`CHANGELOG.md` record the release |

## Out of scope
Windows; image-matching ("click the thing that looks like this"); recording video; changing the OS's privacy
settings (the owner always grants them). An ade-terminal project skill that uses `desk` is a follow-up there.
