#!/bin/bash
# Story K14 checks for the desktop plugin (docs/stories/K14-desktop-app-skill.md). No model calls, no real click,
# key, capture or permission change: every OS tool desk drives (screencapture, osascript, cliclick, xdotool, import,
# scrot, xvfb-run, tccutil) is a stub on PATH that records its arguments, and the launched "app" is a plain sleep.
# Called by tests/run.sh; exit 0 = pass. Each check is named by its AC. Usage: tests/desktop.sh [repo-root].
R="${1:-$(cd "$(dirname "$0")/.." && pwd)}"; cd "$R" || exit 1
P="$R/plugins/desktop"; DESK="$P/bin/desk"; SK="$P/skills/desktop/SKILL.md"
T="$(cd "$(mktemp -d)" && pwd -P)"; rc=0
fail() { echo "FAIL: $*"; rc=1; }
cleanup() { for d in "$T"/proj*; do [ -d "$d" ] && (cd "$d" && "$DESK" stop >/dev/null 2>&1); done; rm -rf "$T"; }
trap cleanup EXIT

# ------------------------------------------------------------------ files: the skill, README, release (AC1, 8, 9, 10)
python3 -I - "$R" <<'PY' || rc=1
import json, os, re, sys
R = sys.argv[1]; os.chdir(R); P = "plugins/desktop"; bad = []
def read(p):
    try: return open(p).read()
    except OSError: bad.append(f"{p}: missing"); return ""
def section(s, h):
    m = re.search(rf"^## {re.escape(h)}\n(.*?)(?=^## |\Z)", s, re.S | re.M); return m.group(1) if m else ""
sk = read(f"{P}/skills/desktop/SKILL.md")
# AC1: front matter, description words, the app-type table
if not sk.startswith("---\nname: desktop\n"): bad.append("AC1: SKILL.md front matter name is not desktop")
d = re.search(r"^description: (.*)$", sk, re.M); d = d.group(1).lower() if d else ""
for w in ("desktop app", "test", "automation"):
    if w not in d: bad.append(f"AC1: description does not say '{w}'")
rows = {r.split("|")[1].strip().lower(): r for r in sk.splitlines() if r.startswith("|") and not r.startswith("|---")}
for app, path in (("electron", "_electron"), ("tauri", "tauri-driver"), ("native", "desk"), ("cli or tui", "tmux")):
    hit = [r for k, r in rows.items() if app in k]
    if not hit or path not in hit[0]: bad.append(f"AC1: app-type table has no '{app}' row naming {path}")
for c in ("desk check", "desk launch --", "desk wait", "desk tree", "desk click", "desk key", "desk type", "desk shot", "desk stop"):
    if c not in sk: bad.append(f"AC1: SKILL.md does not name {c}")
ask = section(sk, "Ask first").lower()
# AC8: never type a password, code or payment detail
if not re.search(r"never type[^.\n]*password[^.\n]*code[^.\n]*payment", ask): bad.append("AC8: '## Ask first' does not say never to type a password, code or payment detail")
# AC9: only the launched app; ask before another app, a whole-screen capture, and sending, buying, deleting, a setting
if not re.search(r"only the app you launched", ask): bad.append("AC9: '## Ask first' does not say drive only the app you launched")
for need, pat in (("another app", r"any other app"), ("a whole-screen capture", r"whole[- ]screen"),
                  ("sends", r"\bsends\b"), ("buys", r"\bbuys\b"), ("deletes", r"\bdeletes\b"), ("changes a setting", r"changes a setting")):
    if not re.search(pat, ask): bad.append(f"AC9: '## Ask first' does not name {need}")
# AC10: README, permission block, marketplace, VERSION and CHANGELOG
rd = read(f"{P}/README.md")
blocks = re.findall(r"```json\n(.*?)```", rd, re.S)
if len(blocks) != 1: bad.append(f"AC10: README has {len(blocks)} json blocks, want 1 permission block")
else:
    try:
        perm = json.loads(blocks[0]).get("permissions", {})
        if "Bash(desk *)" not in perm.get("ask", []): bad.append("AC10: permission block does not ask for Bash(desk *)")
        if any("desk" in r for r in perm.get("allow", [])): bad.append("AC10: permission block allows a desk command")
    except ValueError as e: bad.append(f"AC10: permission block is not valid JSON ({e})")
for need in (".ade/desk/", "Screen Recording", "Accessibility", "paste-guard"):
    if need not in rd: bad.append(f"AC10: README does not name {need}")
pj = json.load(open(f"{P}/.claude-plugin/plugin.json")) if os.path.exists(f"{P}/.claude-plugin/plugin.json") else {}
if pj.get("name") != "desktop" or not pj.get("version"): bad.append("AC10: plugin.json has no name desktop and version")
m = json.load(open(".claude-plugin/marketplace.json"))
if not any(p["name"] == "desktop" and p["source"] == "./plugins/desktop" for p in m["plugins"]): bad.append("AC10: marketplace.json does not list desktop")
v = open("VERSION").read().strip(); ch = open("CHANGELOG.md").read()
if v in ("0.11.0",) or f"\n## {v}\n" not in ch: bad.append(f"AC10: VERSION {v} is not a new release with a CHANGELOG entry")
latest = ch.split("\n## ")[1] if "\n## " in ch else ""
if "`desktop` plugin" not in latest or "K14" not in latest: bad.append("AC10: the latest CHANGELOG entry does not record the desktop plugin (K14)")
if not os.access(f"{P}/bin/desk", os.X_OK): bad.append("AC10: plugins/desktop/bin/desk is not executable")
if "desk" not in open("README.md").read(): bad.append("AC10: the root README does not list the desktop plugin")
print("\n".join("FAIL: " + b for b in bad)) if bad else None
sys.exit(1 if bad else 0)
PY
[ -x "$DESK" ] || { echo "FAIL: $DESK missing or not executable"; exit 1; }

# ------------------------------------------------------------------ the stubs
S="$T/stub"; mkdir -p "$S"; LOG="$T/log"
for t in screencapture cliclick xdotool import scrot tccutil; do
  cat > "$S/$t" <<EOF
#!/bin/bash
{ printf '%s' "$t"; for a in "\$@"; do printf ' [%s]' "\$a"; done; echo; } >> "$LOG"
EOF
done
# screencapture / import / scrot write a file to their last argument, as the real ones do
cat >> "$S/screencapture" <<'EOF'
[ -n "$STUB_NOFILE" ] || printf 'PNG' > "${!#}"
EOF
cat >> "$S/import" <<'EOF'
printf 'PNG' > "${!#}"
EOF
cat >> "$S/scrot" <<'EOF'
printf 'PNG' > "${!#}"
EOF
# xdotool: a window for the first pid searched; its geometry; which window is active
cat >> "$S/xdotool" <<'EOF'
case "$1" in
  search) [ -n "$STUB_WIN" ] && echo "${STUB_WIN%% *}" ;;
  getwindowgeometry) set -- $STUB_WIN; printf 'WINDOW=%s\nX=%s\nY=%s\nWIDTH=%s\nHEIGHT=%s\nSCREEN=0\n' "$1" "$2" "$3" "$4" "$5" ;;
  getactivewindow|getwindowfocus) [ "$STUB_FRONT" = other ] && echo 999 || echo "${STUB_WIN%% *}" ;;
esac; exit 0
EOF
# osascript: desk's one JXA script, run(argv) with argv[0] the action. STUB_WIN is "wid x y w h" for the first pid
cat > "$S/osascript" <<EOF
#!/bin/bash
{ printf 'osascript'; for a in "\$@"; do case "\$a" in *run\(argv\)*) printf ' [<script>]' ;; *) printf ' [%s]' "\$a" ;; esac; done; echo; } >> "$LOG"
EOF
cat >> "$S/osascript" <<'EOF'
[ "$1 $2 $3" = "-l JavaScript -e" ] || { echo "osascript stub: unexpected call" >&2; exit 9; }
case "$4" in *run\(argv\)*) ;; *) echo "osascript stub: no run(argv) script" >&2; exit 9 ;; esac
shift 4; act="$1"; shift
case "$act" in
  perms) echo "${STUB_PERMS:-screen=1 ax=1}" ;;
  windows) [ -n "$STUB_WIN" ] && { set -- $STUB_WIN "$1"; echo "$1 $6 $2 $3 $4 $5"; } ;;
  at) [ -n "$STUB_COVER" ] && echo "$STUB_COVER" || echo "$3" ;;
  raise) [ "$STUB_FRONT" = other ] && echo "front=1" || echo "front=$1" ;;
  tree) printf '%b' "$STUB_TREE" ;;
  *) exit 9 ;;
esac
EOF
cat > "$S/xvfb-run" <<EOF
#!/bin/bash
{ printf 'xvfb-run'; for a in "\$@"; do printf ' [%s]' "\$a"; done; echo; } >> "$LOG"
EOF
cat >> "$S/xvfb-run" <<'EOF'
while [ $# -gt 0 ]; do case "$1" in -a) shift ;; -s|-n) shift 2 ;; *) break ;; esac; done
DISPLAY=:99 exec "$@"
EOF
chmod +x "$S"/*
export PATH="$S:$PATH" STUB_WIN="" STUB_FRONT="" STUB_PERMS="" STUB_TREE="" STUB_COVER=""
unset STUB_NOFILE
n=0
proj() { n=$((n+1)); D="$T/proj$n"; mkdir -p "$D"; git -C "$D" init -q; cd "$D" || exit 1; : > "$LOG"; }
desk() { "$DESK" "$@"; }
logged() { grep -F -- "$1" "$LOG" >/dev/null; }

# ------------------------------------------------------------------ AC2: desk check
export DESK_OS=mac
proj
out="$(STUB_PERMS="screen=0 ax=0" desk check 2>&1)"; code=$?
[ $code -ne 0 ] || fail "AC2: desk check exits 0 with both permissions missing"
echo "$out" | grep -q "Screen Recording: missing" || fail "AC2: does not report Screen Recording missing: [$out]"
echo "$out" | grep -q "Accessibility: missing" || fail "AC2: does not report Accessibility missing: [$out]"
echo "$out" | grep -q "System Settings → Privacy & Security → Screen Recording" || fail "AC2: does not name the Screen Recording pane: [$out]"
echo "$out" | grep -q "System Settings → Privacy & Security → Accessibility" || fail "AC2: does not name the Accessibility pane: [$out]"
out="$(STUB_PERMS="screen=1 ax=0" desk check 2>&1)"; code=$?
[ $code -ne 0 ] || fail "AC2: desk check exits 0 with Accessibility missing"
echo "$out" | grep -q "Screen Recording: granted" || fail "AC2: does not report Screen Recording granted: [$out]"
out="$(STUB_PERMS="screen=1 ax=1" desk check 2>&1)" || fail "AC2: desk check exits non-zero with everything granted: [$out]"
echo "$out" | grep -q "Accessibility: granted" || fail "AC2: does not report Accessibility granted: [$out]"
echo "$out" | grep -q "Privacy & Security" && fail "AC2: names a pane to turn on when nothing is missing"
logged tccutil && fail "AC2: desk check ran tccutil (it never changes a permission)"
out="$(DESK_OS=windows desk check 2>&1)" && fail "AC2: desk check on Windows exits 0"
echo "$out" | grep -qi "not supported yet" || fail "AC2: desk check on Windows does not say not supported yet: [$out]"

# ------------------------------------------------------------------ AC4 (before launch): refuse with no app
for c in "click 1 1" "key return" "type hello"; do
  out="$(desk $c 2>&1)" && fail "AC4: desk $c ran with no app launched"
  echo "$out" | grep -qi "no app" || fail "AC4: desk $c does not say no app was launched: [$out]"
done
logged cliclick && fail "AC4: cliclick ran with no app launched"

# ------------------------------------------------------------------ AC3: launch records the pid; wait has a time limit
out="$(desk launch -- sleep 61 2>&1)" || fail "AC3: desk launch failed: [$out]"
SF="$D/.ade/desk/session"
pid="$(sed -n 's/^pid=//p' "$SF" 2>/dev/null)"
[ -n "$pid" ] || fail "AC3: no pid in $SF"
[ -n "$pid" ] && ps -o command= -p "$pid" 2>/dev/null | grep -q "sleep 61" || fail "AC3: the session's pid $pid is not the launched command"
echo "$out" | grep -q "$pid" || fail "AC3: desk launch does not print the pid: [$out]"
out="$(desk launch -- sleep 62 2>&1)" && fail "AC3: a second launch ran while the first app is running"
start=$(date +%s); out="$(desk wait --timeout 1 2>&1)"; code=$?; took=$(( $(date +%s) - start ))
[ $code -ne 0 ] || fail "AC3: desk wait succeeded with no window"
echo "$out" | grep -q "no window" || fail "AC3: desk wait's failure is not clear: [$out]"
[ $took -le 4 ] || fail "AC3: desk wait --timeout 1 took ${took}s"
logged "osascript [-l] [JavaScript] [-e] [<script>] [windows] [$pid]" || fail "AC3: desk wait did not look for windows of pid $pid"
export STUB_WIN="4242 100 200 800 600"
out="$(desk wait --timeout 2 2>&1)" || fail "AC3: desk wait failed with a window present: [$out]"
echo "$out" | grep -q "4242" || fail "AC3: desk wait does not name the window: [$out]"

# ------------------------------------------------------------------ AC4 + AC5: raise first, click relative to the window
: > "$LOG"
desk click 10 20 >/dev/null 2>&1 || fail "AC5: desk click 10 20 failed"
logged "cliclick [c:110,220]" || fail "AC5: cliclick did not get the window origin plus x and y: [$(cat "$LOG")]"
r="$(grep -n "\[raise\] \[$pid\]" "$LOG" | head -1 | cut -d: -f1)"; c="$(grep -n "^cliclick" "$LOG" | head -1 | cut -d: -f1)"
[ -n "$r" ] && [ -n "$c" ] && [ "$r" -lt "$c" ] || fail "AC4: click did not raise pid $pid's window before clicking"
: > "$LOG"
for a in "800 10" "10 600" "-1 5" "1.5 2" "1" "1 2 3" "1e3 2"; do
  desk click $a >/dev/null 2>&1 && fail "AC5: desk click $a (outside the window or not two integers) was not refused"
done
logged cliclick && fail "AC5: cliclick ran for a refused click"
: > "$LOG"
desk key "cmd+shift+c" >/dev/null 2>&1 || fail "AC4: desk key cmd+shift+c failed"
logged "cliclick [kd:cmd,shift] [t:c] [ku:cmd,shift]" || fail "AC4: key did not reach cliclick as kd/t/ku: [$(cat "$LOG")]"
logged "[raise] [$pid]" || fail "AC4: key did not raise the window"
: > "$LOG"
desk key return >/dev/null 2>&1 && logged "cliclick [kp:return]" || fail "AC4: desk key return did not send kp:return"
: > "$LOG"
for k in 'cmd+c t:x' 'cmd+c,kp:esc' 'cmd;c' '$(id)' 'cmd+' '' 'hyper+c' 'cmd+cc' 'cmd+shift' 'kp:return' 'c:1,1'; do
  desk key "$k" >/dev/null 2>&1 && fail "AC4: desk key '$k' was not refused"
done
logged cliclick && fail "AC4: cliclick ran for a refused key"
: > "$LOG"
txt='He said "hi"; $(rm -rf /) `id` & it'\''s t:x,c:1,1 100%'
desk type "$txt" >/dev/null 2>&1 || fail "AC4: desk type with quotes and shell characters failed"
logged "cliclick [t:$txt]" || fail "AC4: type did not pass the text verbatim as one argument: [$(cat "$LOG")]"
logged "[raise] [$pid]" || fail "AC4: type did not raise the window"
: > "$LOG"
desk type "$(printf 'line\nnext')" >/dev/null 2>&1 && fail "AC4: desk type with a newline was not refused"
desk type "" >/dev/null 2>&1 && fail "AC4: desk type with empty text was not refused"
logged cliclick && fail "AC4: cliclick ran for refused text"
# another app in front after raising: refuse, never act
: > "$LOG"
export STUB_FRONT=other
for c in "click 1 1" "key return" "type hello"; do
  out="$(desk $c 2>&1)" && fail "AC4: desk $c acted with another app in front"
  echo "$out" | grep -qi "front" || fail "AC4: desk $c does not say another app is in front: [$out]"
done
logged cliclick && fail "AC4: cliclick ran with another app in front"
export STUB_FRONT=""
# another app's window over the point (a floating panel, a notification): refuse the click
: > "$LOG"
out="$(STUB_COVER=1 desk click 10 20 2>&1)" && fail "AC4: desk click clicked through another app's window over the point"
echo "$out" | grep -qi "another app's window" || fail "AC4: a covered click does not say why: [$out]"
logged cliclick && fail "AC4: cliclick ran on a covered point"
logged "[at] [110] [220]" || fail "AC4: click did not check which window is at the point"

# ------------------------------------------------------------------ AC8: type refuses secret-looking text
: > "$LOG"
gh="gh""p_$(printf 'a1B2c3D4%.0s' 1 2 3 4 5)"; aws="AKI""A$(printf 'Q%.0s' {1..14})7Z"
pem="-----BEGIN RSA PRIV""ATE KEY-----"; ant="sk-""ant-api03-$(printf 'x9%.0s' {1..12})"
for s in "$gh" "my key is $aws ok" "$pem" "$ant"; do
  out="$(desk type "$s" 2>&1)" && fail "AC8: desk type did not refuse a secret-looking text"
  case "$out" in *"$s"*) fail "AC8: the refusal repeats the secret" ;; esac
done
logged cliclick && fail "AC8: cliclick ran for a secret-looking text"
desk type "deadbeefcafe0123456789abcdef0123456789ab" >/dev/null 2>&1 || fail "AC8: a git SHA was refused as a secret"

# ------------------------------------------------------------------ AC6: window-only shot into .ade/evidence/
: > "$LOG"
out="$(desk shot --name K14-proof 2>&1)" || fail "AC6: desk shot failed: [$out]"
png="$(ls "$D"/.ade/evidence/*/*-K14-proof.png 2>/dev/null | head -1)"
[ -n "$png" ] && [ -s "$png" ] || fail "AC6: no <time>-K14-proof.png under .ade/evidence/<date>/: [$out]"
txtf="${png%.png}.txt"
[ -f "$txtf" ] || fail "AC6: no .txt beside the png"
grep -q "^what: .*4242" "$txtf" 2>/dev/null || fail "AC6: the .txt does not say what (the window): [$(cat "$txtf" 2>/dev/null)]"
grep -qE "^when: [0-9]{4}-[0-9]{2}-[0-9]{2}T" "$txtf" 2>/dev/null || fail "AC6: the .txt does not say when"
grep -q "^command: desk shot --name K14-proof" "$txtf" 2>/dev/null || fail "AC6: the .txt does not say which command"
grep -q "^app: sleep 61" "$txtf" 2>/dev/null || fail "AC6: the .txt does not name the launched app"
logged "screencapture [-x] [-o] [-l] [4242] [$png]" || fail "AC6: screencapture did not capture window 4242 by id: [$(cat "$LOG")]"
grep "^screencapture" "$LOG" | grep -vq "\[-l\]" && fail "AC6: a screencapture call without -l (the whole screen)"
echo "$out" | grep -qF "$png" || fail "AC6: desk shot does not print the saved path"
desk shot --name K14-proof >/dev/null 2>&1 || fail "AC6: a second shot with the same name failed"
[ "$(ls "$D"/.ade/evidence/*/*K14-proof*.png | wc -l | tr -d ' ')" = 2 ] || fail "AC6: a second shot replaced the first"
[ "$(cat "$D/.ade/evidence/.gitignore" 2>/dev/null)" = "*" ] || fail "AC6: .ade/evidence/ is not git-ignored"
for bad in "../x" "a/b" ".hidden" "a b" "$(printf 'x%.0s' {1..81})"; do
  desk shot --name "$bad" >/dev/null 2>&1 && fail "AC6: desk shot --name '$bad' was not refused"
done
out="$(STUB_NOFILE=1 desk shot --name empty 2>&1)" && fail "AC6: desk shot succeeded with no image written"
# no Screen Recording: screencapture would save the wallpaper, not the window; refuse before capturing
: > "$LOG"
out="$(STUB_PERMS="screen=0 ax=1" desk shot --name noperm 2>&1)" && fail "AC6: desk shot ran without Screen Recording"
echo "$out" | grep -q "Screen Recording" || fail "AC6: a shot without Screen Recording does not say so: [$out]"
logged screencapture && fail "AC6: screencapture ran without Screen Recording"

# ------------------------------------------------------------------ AC7: the tree, one line per element
export STUB_TREE='AXWindow\tDemo\t100\t200\t800\t600\nAXButton\tSave\t150\t250\t80\t30\nAXTextField\tName\tline\t120\t300\t200\t24\n'
out="$(desk tree 2>&1)" || fail "AC7: desk tree failed: [$out]"
want="$(printf 'AXWindow\tDemo\t0\t0\t800\t600\nAXButton\tSave\t50\t50\t80\t30')"
echo "$out" | head -2 | diff -q - <(echo "$want") >/dev/null || fail "AC7: tree lines are not role, title, x, y, w, h relative to the window: [$out]"
[ "$(echo "$out" | wc -l | tr -d ' ')" = 3 ] || fail "AC7: an element with a tab in its title did not stay one line: [$out]"
echo "$out" | sed -n 3p | grep -q "^AXTextField	Name line	20	100	200	24$" || fail "AC7: a title's tab was not flattened: [$out]"
logged "[tree] [$pid]" || fail "AC7: desk tree did not read pid $pid's window"

# ------------------------------------------------------------------ AC4 (after): the launched pid ended or was reused
kill "$pid" 2>/dev/null; sleep 0.3
: > "$LOG"
for c in "click 1 1" "key return" "type hello" "shot" "tree"; do
  out="$(desk $c 2>&1)" && fail "AC4: desk $c ran after the launched app ended"
  echo "$out" | grep -qi "ended" || fail "AC4: desk $c does not say the app has ended: [$out]"
done
logged cliclick && fail "AC4: cliclick ran after the app ended"
logged screencapture && fail "AC4: screencapture ran after the app ended"
# a reused pid: alive, but not the process that was launched (another start time)
sleep 63 & other=$!
printf 'pid=%s\nstart=Thu Jan  1 00:00:00 1970\ncmd=sleep 61\ndisplay=\n' "$other" > "$SF"
out="$(desk click 1 1 2>&1)" && fail "AC4: desk click acted on a reused pid"
echo "$out" | grep -qi "ended" || fail "AC4: a reused pid is not reported as the app having ended: [$out]"
desk stop >/dev/null 2>&1
kill -0 "$other" 2>/dev/null || fail "AC4: desk stop killed a process it did not launch (a reused pid)"
kill "$other" 2>/dev/null
[ -f "$SF" ] && fail "AC4: desk stop left the session file behind"
# a session file that is not desk's: refused, never sourced
printf 'pid=$(touch %s/pwned)\nstart=x\n' "$T" > "$SF"
desk click 1 1 >/dev/null 2>&1 && fail "AC4: a malformed session file was accepted"
[ -e "$T/pwned" ] && fail "AC4: the session file was run as shell"
rm -f "$SF"

# ------------------------------------------------------------------ stop: ends the launched app
desk launch -- sleep 64 >/dev/null 2>&1; pid="$(sed -n 's/^pid=//p' "$SF")"
desk stop >/dev/null 2>&1 || fail "stop: desk stop failed"
sleep 0.3; kill -0 "$pid" 2>/dev/null && fail "stop: the launched app $pid is still running after desk stop"

# ------------------------------------------------------------------ outside a repository: the session in a temp dir
O="$T/plain"; mkdir -p "$O"; cd "$O" || exit 1
TMPDIR="$T/tmp" desk launch -- sleep 65 >/dev/null 2>&1 || fail "session: desk launch outside a repository failed"
ls "$T"/tmp/desk-*/session >/dev/null 2>&1 || fail "session: no session file in the temp dir outside a repository"
[ -e "$O/.ade" ] && fail "session: desk wrote .ade/ outside a repository"
TMPDIR="$T/tmp" desk stop >/dev/null 2>&1

# ------------------------------------------------------------------ Linux: xdotool, import, xvfb-run
export DESK_OS=linux; unset DISPLAY; export STUB_WIN="777 30 40 640 480"
proj
out="$(desk check 2>&1)" || fail "linux: desk check with the tools present failed: [$out]"
out="$(desk launch -- sleep 66 2>&1)" || fail "linux: desk launch failed: [$out]"
for _ in 1 2 3 4 5 6 7 8 9 10; do logged "xvfb-run [-a]" && break; sleep 0.2; done   # the app starts in the background
logged "xvfb-run [-a]" || fail "linux: with no DISPLAY, launch did not run the app under xvfb-run: [$(cat "$LOG")]"
pid="$(sed -n 's/^pid=//p' "$D/.ade/desk/session")"
desk wait --timeout 3 >/dev/null 2>&1 || fail "linux: desk wait failed"
grep "^xdotool \[search\]" "$LOG" | grep -q "\[--pid\]" || fail "linux: wait did not search windows by pid"
: > "$LOG"
desk click 5 6 >/dev/null 2>&1 || fail "linux: desk click failed"
logged "xdotool [mousemove] [--sync] [35] [46] [click] [1]" || fail "AC5 (linux): xdotool did not get origin plus x and y: [$(cat "$LOG")]"
logged "xdotool [windowactivate] [--sync] [777]" || fail "AC4 (linux): click did not raise the window"
: > "$LOG"
desk key "ctrl+shift+t" >/dev/null 2>&1 && logged "xdotool [key] [--clearmodifiers] [--] [ctrl+shift+t]" || fail "linux: key: [$(cat "$LOG")]"
: > "$LOG"
desk type -- "-x \$y" >/dev/null 2>&1 && logged "xdotool [type] [--delay] [20] [--] [-x \$y]" || fail "linux: type: [$(cat "$LOG")]"
: > "$LOG"
desk shot --name lin >/dev/null 2>&1 || fail "linux: desk shot failed"
logged "import [-window] [777]" || fail "AC6 (linux): import did not capture window 777: [$(cat "$LOG")]"
grep "^import" "$LOG" | grep -q "root" && fail "AC6 (linux): import captured the root window"
desk stop >/dev/null 2>&1

[ $rc = 0 ] && echo "desktop: ok"; exit $rc
