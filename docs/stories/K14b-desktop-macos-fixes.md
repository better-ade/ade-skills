# K14b: desk on a real Mac (K14 follow-up, release 0.12.1)

Status: **Approved** (owner, 2026-11-30, after a real-use run of K14's `desk` on macOS 26 with no Screen Recording or
Accessibility granted; on the permissions: "if it's permission then we need to ask user to allow it"). Risk: **high**
(the same skill: it clicks and types in apps on the owner's computer and captures its screen). Review: the build's
thorough review plus one adversarial pass, on the stronger model; at most one fix round. Verification command:
`bash tests/run.sh` (it runs `tests/desktop.sh`).

## What the run found
1. Every click was refused: the Dock owns a visible full-display window at layer 20 over every app, and `desk click`
   took it for "another app's window" over the point.
2. Without Accessibility, `cliclick` prints a warning, drops the events and exits 0, so `desk key` and `desk type`
   reported success for input that never arrived; `desk tree` printed nothing and exited 0.
3. TextEdit and Calculator started from `/System/Applications/.../MacOS/...` are SIGKILLed by macOS launch constraints
   (Ventura and later); `desk` said only "the command ended at once".
4. `desk check` named the panes, but gave the owner no way to be asked.

## Decisions
- `--ask` is a flag, not the default: plain `desk check` stays a read-only report (and names `desk check --ask`), so
  opening System Settings and showing prompts happens only when the agent means to ask.
- The click check passes over one window only, once: owner bundle `com.apple.dock` (at
  `/System/Library/CoreServices/Dock.app`), layer 20, visible, covering a whole display. Any other window, or a line `desk` cannot read, still refuses the click (fail-safe). The decision is in the
  shell (`at_owner`), so the tests exercise it; the JXA only reports the windows at the point.

## Acceptance criteria (`tests/desktop.sh`, no model calls; every OS tool is a stub on `PATH`)
| AC | Criterion | Test |
|---|---|---|
| 1 | On macOS the Dock's full-display layer-20 window does not block a click; Notification Center, the menu bar, the Dock's bar, another app's full-display layer-20 window, the Dock's full-display window at another layer, a second Dock overlay, an alpha-0 window and an unreadable line still do; `com.apple.dock` is reported only for `/System/Library/CoreServices/Dock.app` | `K14b AC1` |
| 2 | Without Accessibility, `click`, `key`, `type` and `tree` exit 1, say Accessibility is missing and name `desk check --ask`, and send nothing (no `cliclick`, no raise, no tree read) | `K14b AC2` |
| 3 | A `cliclick` warning, or a non-zero `cliclick` exit, makes `click`, `key` and `type` exit 1 with no success line | `K14b AC3` |
| 4 | `desk tree` that reads no elements exits non-zero | `K14b AC4` |
| 5 | A launch killed at once with exit 137 on macOS fails with the exit status and the hint "macOS only lets launchd start apps in /System/Applications; desk drives apps you build or install elsewhere"; an ordinary exit, or Linux, gets no hint | `K14b AC5` |
| 6 | `desk check --ask` calls macOS's Screen Recording and Accessibility prompts and opens their two Privacy & Security panes for what is missing only, tells the owner to turn the app on and quit and reopen it, still exits 1; plain `check` asks nothing; `desk` holds no `tccutil`, `defaults write`, `TCC.db` or `sqlite3`; on Linux `--ask` opens nothing | `K14b AC6` |
| 7 | The skill says: when a permission is missing, run `desk check --ask`, then stop, tell the owner which and why, and wait; never report a click, key or type as done unless desk said so with exit 0; don't open Mission Control while desk drives an app. The README names `desk check --ask`, quit and reopen, and `/System/Applications` | `K14b AC7` |
| 8 | `VERSION` 0.12.1, the plugin 0.1.1, a `## 0.12.1` CHANGELOG entry recording K14b, and this story at risk high | `K14b AC8` |

## Out of scope
Granting or changing any permission (the owner always does); other pass-through system layers beyond the Dock's
overlay; Windows. Known gap, not covered: with Launchpad or Mission Control open over the app, the Dock's overlay may
take the click while `desk` passes over it.
