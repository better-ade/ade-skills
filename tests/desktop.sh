#!/bin/bash
# Story K14 and K14b checks for the desktop plugin (docs/stories/K14-desktop-app-skill.md and
# K14b-desktop-macos-fixes.md). No model calls, no real click, key, capture, permission prompt or change: every OS
# tool desk drives (screencapture, osascript, cliclick, xdotool, import, scrot, xvfb-run, tccutil, open) is a stub on
# PATH that records its arguments, and the launched "app" is a plain sleep.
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
# ------------------------------------------------------------------ K14b (docs/stories/K14b-desktop-macos-fixes.md): files
python3 -I - "$R" <<'PY' || rc=1
import json, os, re, sys
R = sys.argv[1]; os.chdir(R); P = "plugins/desktop"; bad = []
def read(p):
    try: return open(p).read()
    except OSError: bad.append(f"{p}: missing"); return ""
sk = read(f"{P}/skills/desktop/SKILL.md"); rd = read(f"{P}/README.md"); src = read(f"{P}/bin/desk")
# K14b AC6: desk only asks; it never writes a privacy setting itself
for w in ("tccutil", "defaults write", "TCC.db", "sqlite3"):
    if w in src: bad.append(f"K14b AC6: bin/desk mentions {w} (desk never changes a permission)")
# K14b AC1: com.apple.dock is reported only for the Dock at its system path, not any app claiming the bundle id
if not re.search(r"bundleURL[^\n]*\n?[^\n]*/System/Library/CoreServices/Dock\.app", src):
    bad.append("K14b AC1: the at action does not check the Dock's bundleURL is /System/Library/CoreServices/Dock.app")
if re.search(r"if \(a && !a\.isNil\(\) && !a\.bundleIdentifier\.isNil\(\)\) bid = ", src):
    bad.append("K14b AC1: the at action still reports any app's bundle id unchecked")
# K14b AC7 (fix round): Mission Control
for name, text in (("SKILL.md", sk), ("README", rd)):
    if "Don't open Mission Control while desk drives an app: its clicks may land there." not in re.sub(r"\s+", " ", text):
        bad.append(f"K14b AC7: {name} does not warn against opening Mission Control")
# K14b AC7: the skill runs the ask, then stops and waits; never reports an action not confirmed by exit 0
flat = re.sub(r"\s+", " ", sk)
if not re.search(r"desk check --ask[^.]*then stop[^.]*\bwait", flat, re.I):
    bad.append("K14b AC7: SKILL.md does not say to run desk check --ask, then stop and wait for the owner")
if not re.search(r"never report a click, key or type as done unless desk said so with exit 0", flat, re.I):
    bad.append("K14b AC7: SKILL.md does not say never to report a click, key or type done unless desk exited 0")
for need in ("desk check --ask", "/System/Applications", "quit and reopen"):
    if need not in re.sub(r"\s+", " ", rd): bad.append(f"K14b AC7: README does not name {need}")
# K14b AC8: the release
if tuple(map(int, open("VERSION").read().strip().split("."))) < (0, 12, 1): bad.append("K14b AC8: VERSION is below 0.12.1")
pj = json.load(open(f"{P}/.claude-plugin/plugin.json"))
if pj.get("version") != "0.1.1": bad.append("K14b AC8: plugins/desktop plugin.json version is not 0.1.1")
# The entry sits under the version that shipped K14b (0.12.1); later versions raise VERSION past it.
ch = open("CHANGELOG.md").read(); e = re.search(r"^## 0\.12\.1\n(.*?)(?=^## |\Z)", ch, re.S | re.M)
if not e or "K14b" not in e.group(1): bad.append("K14b AC8: CHANGELOG.md has no 0.12.1 entry recording K14b")
st = read("docs/stories/K14b-desktop-macos-fixes.md")
if not re.search(r"Risk: \*\*high\*\*", st): bad.append("K14b AC8: the story does not set Risk: **high**")
print("\n".join("FAIL: " + b for b in bad)) if bad else None
sys.exit(1 if bad else 0)
PY
[ -x "$DESK" ] || { echo "FAIL: $DESK missing or not executable"; exit 1; }

# ------------------------------------------------------------------ the stubs
S="$T/stub"; mkdir -p "$S"; LOG="$T/log"
for t in screencapture cliclick xdotool import scrot tccutil open; do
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
# cliclick without Accessibility: the real one prints this warning, drops the events and exits 0
cat >> "$S/cliclick" <<'EOF'
[ -n "$STUB_AXWARN" ] && echo "WARNING: Accessibility privileges not enabled. Many actions may fail."
[ -n "$STUB_CLIFAIL" ] && exit 1
exit 0
EOF
# xdotool: a window for the first pid searched; its geometry; which window is active
cat >> "$S/xdotool" <<'EOF'
case "$1" in
  search) [ -n "$STUB_WIN" ] && echo "${STUB_WIN%% *}" ;;
  getwindowgeometry) set -- $STUB_WIN; printf 'WINDOW=%s\nX=%s\nY=%s\nWIDTH=%s\nHEIGHT=%s\nSCREEN=0\n' "$1" "$2" "$3" "$4" "$5" ;;
  getactivewindow|getwindowfocus) [ "$STUB_FRONT" = other ] && echo 999 || echo "${STUB_WIN%% *}" ;;
  getmouselocation) w="${STUB_WIN%% *}"; [ -n "$STUB_COVER" ] && w=555; printf 'X=1\nY=1\nSCREEN=0\nWINDOW=%s\n' "$w" ;;
  getwindowpid) if [ "$2" = 555 ]; then echo "$STUB_COVER"; else sed -n 's/^pid=//p' .ade/desk/session; fi ;;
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
  windows) [ -n "$STUB_WIN" ] || exit 0
    o="$1"; [ -n "$STUB_WINPID" ] && { o=""; for a in "$@"; do [ "$a" = "$STUB_WINPID" ] && o="$a"; done; [ -n "$o" ] || exit 0; }
    set -- $STUB_WIN; echo "$1 $o $2 $3 $4 $5" ;;
  # at: the windows at the point, front to back: pid layer visible covers-a-display bundle-id
  at) if [ -n "$STUB_AT" ]; then printf '%b' "$STUB_AT"
      elif [ -n "$STUB_COVER" ]; then echo "$STUB_COVER 0 1 0 com.example.other"; echo "$3 0 1 0 -"
      else echo "$3 0 1 0 -"; fi ;;
  askscreen|askax) echo asked ;;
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
# ps: the real one, except a uid query answers STUB_UID when set (a process of another user)
cat > "$S/ps" <<EOF
#!/bin/bash
[ -n "\$STUB_UID" ] && [ "\$1 \$2 \$3" = "-o uid= -p" ] && { echo " \$STUB_UID"; exit 0; }
exec $(command -v ps) "\$@"
EOF
chmod +x "$S"/*
export PATH="$S:$PATH" STUB_WIN="" STUB_FRONT="" STUB_PERMS="" STUB_TREE="" STUB_COVER="" STUB_WINPID="" STUB_UID=""
unset STUB_NOFILE STUB_AT STUB_AXWARN STUB_CLIFAIL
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
# K14b AC6: plain check only reports (and names the ask); check --ask triggers macOS's own prompts and opens the panes
: > "$LOG"
out="$(STUB_PERMS="screen=0 ax=0" desk check 2>&1)"
echo "$out" | grep -q "desk check --ask" || fail "K14b AC6: desk check with a permission missing does not name desk check --ask: [$out]"
logged "[askscreen]" && fail "K14b AC6: plain desk check asked for Screen Recording"
logged "[askax]" && fail "K14b AC6: plain desk check asked for Accessibility"
logged "open " && fail "K14b AC6: plain desk check opened System Settings"
: > "$LOG"
out="$(STUB_PERMS="screen=0 ax=0" desk check --ask 2>&1)"; code=$?
[ $code = 1 ] || fail "K14b AC6: desk check --ask with both missing exits $code, want 1 (still missing until the owner allows it)"
logged "[askscreen]" || fail "K14b AC6: --ask did not call the Screen Recording prompt: [$(cat "$LOG")]"
logged "[askax]" || fail "K14b AC6: --ask did not call the Accessibility prompt: [$(cat "$LOG")]"
logged "open [x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture]" || fail "K14b AC6: --ask did not open the Screen Recording pane: [$(cat "$LOG")]"
logged "open [x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility]" || fail "K14b AC6: --ask did not open the Accessibility pane: [$(cat "$LOG")]"
[ "$(grep -c '^open ' "$LOG")" = 2 ] || fail "K14b AC6: --ask ran open other than the two panes: [$(cat "$LOG")]"
echo "$out" | grep -qi "quit and reopen" || fail "K14b AC6: --ask does not tell the owner to quit and reopen the app: [$out]"
echo "$out" | grep -qi "never changes" || fail "K14b AC6: --ask does not say desk never changes the setting: [$out]"
logged tccutil && fail "K14b AC6: desk check --ask ran tccutil"
: > "$LOG"
out="$(STUB_PERMS="screen=1 ax=0" desk check --ask 2>&1)"
logged "[askscreen]" && fail "K14b AC6: --ask asked for Screen Recording though it is granted"
logged "Privacy_ScreenCapture" && fail "K14b AC6: --ask opened the Screen Recording pane though it is granted"
logged "[askax]" && logged "Privacy_Accessibility" || fail "K14b AC6: --ask with Accessibility missing did not ask for it: [$(cat "$LOG")]"
: > "$LOG"
out="$(STUB_PERMS="screen=1 ax=1" desk check --ask 2>&1)" || fail "K14b AC6: desk check --ask with everything granted exits non-zero: [$out]"
logged "[ask" && fail "K14b AC6: --ask asked with everything granted"
logged "open " && fail "K14b AC6: --ask opened System Settings with everything granted"
desk check --bogus >/dev/null 2>&1; [ $? = 2 ] || fail "K14b AC6: desk check --bogus is not a usage error"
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

# ------------------------------------------------------------------ K14b AC1: the Dock's full-screen layer does not block
# the Dock owns a visible, full-display window at layer 20 over everything (seen on macOS 26): it never takes a click
dock="667 20 1 1 com.apple.dock"
: > "$LOG"
out="$(STUB_AT="$dock\n$pid 0 1 0 -\n" desk click 10 20 2>&1)" || fail "K14b AC1: the Dock's full-screen window blocked a click: [$out]"
logged "cliclick [c:110,220]" || fail "K14b AC1: no click sent past the Dock's full-screen window: [$(cat "$LOG")]"
: > "$LOG"
# fix round: an alpha-0 window is not passed over (only the Dock's overlay is), and at most one Dock overlay is
: > "$LOG"
out="$(STUB_AT="900 0 0 0 com.example.ghost\n$pid 0 1 0 -\n" desk click 10 20 2>&1)" && fail "K14b AC1: an alpha-0 window over the point did not block the click"
logged cliclick && fail "K14b AC1: cliclick ran under an alpha-0 window"
: > "$LOG"
out="$(STUB_AT="$dock\n$dock\n$pid 0 1 0 -\n" desk click 10 20 2>&1)" && fail "K14b AC1: a second Dock overlay window was passed over too"
logged cliclick && fail "K14b AC1: cliclick ran under two Dock overlay windows"
# real overlays still block: Notification Center, the menu bar, the Dock's own bar, a full-display layer-20 window of
# another app, the Dock's full-display window at another layer, a window desk cannot describe
for cover in "766 25 1 0 com.apple.notificationcenterui" "406 24 1 0 -" "667 20 1 0 com.apple.dock" \
             "900 20 1 1 com.example.overlay" "667 25 1 1 com.apple.dock" "garbage"; do
  : > "$LOG"
  out="$(STUB_AT="$dock\n$cover\n$pid 0 1 0 -\n" desk click 10 20 2>&1)" && fail "K14b AC1: '$cover' over the point did not block the click"
  echo "$out" | grep -qi "another app's window" || fail "K14b AC1: a click under '$cover' does not say why: [$out]"
  logged cliclick && fail "K14b AC1: cliclick ran under '$cover'"
done
out="$(STUB_AT="\n" desk click 10 20 2>&1)" && fail "K14b AC1: a click with no window known at the point was not refused"

# ------------------------------------------------------------------ K14b AC2: no Accessibility, no click, key, type or tree
: > "$LOG"
for c in "click 10 20" "key return" "type hello" "tree"; do
  out="$(STUB_PERMS="screen=1 ax=0" desk $c 2>&1)"; code=$?
  [ $code = 1 ] || fail "K14b AC2: desk $c without Accessibility exits $code, want 1: [$out]"
  echo "$out" | grep -q "Accessibility" || fail "K14b AC2: desk $c without Accessibility does not say so: [$out]"
  echo "$out" | grep -q "desk check --ask" || fail "K14b AC2: desk $c without Accessibility does not name desk check --ask: [$out]"
  echo "$out" | grep -qE "^(clicked|sent|typed)" && fail "K14b AC2: desk $c without Accessibility reported success: [$out]"
done
logged cliclick && fail "K14b AC2: cliclick ran without Accessibility"
logged "[raise]" && fail "K14b AC2: desk raised the window without Accessibility (it checks first)"
logged "[tree]" && fail "K14b AC2: desk read the tree without Accessibility"

# ------------------------------------------------------------------ K14b AC3: cliclick's warning or failure is a failure
for v in STUB_AXWARN STUB_CLIFAIL; do
  for c in "click 10 20" "key return" "type hello"; do
    out="$(env "$v=1" "$DESK" $c 2>&1)"; code=$?
    [ $code = 1 ] || fail "K14b AC3: desk $c with $v exits $code, want 1: [$out]"
    echo "$out" | grep -qE "^(clicked|sent|typed)" && fail "K14b AC3: desk $c with $v reported success: [$out]"
  done
done

# ------------------------------------------------------------------ K14b AC4: an empty tree is a failure, not success
out="$(STUB_TREE="" desk tree 2>&1)" && fail "K14b AC4: desk tree with no elements exits 0: [$out]"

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

# ------------------------------------------------------------------ K14b AC5: SIGKILL at once on macOS: the launchd hint
out="$(desk launch -- sh -c 'kill -9 $$' 2>&1)"; code=$?
[ $code = 1 ] || fail "K14b AC5: a launch killed at once exits $code, want 1: [$out]"
echo "$out" | grep -q "macOS only lets launchd start apps in /System/Applications" || fail "K14b AC5: no launchd hint for exit 137 on macOS: [$out]"
echo "$out" | grep -q "137" || fail "K14b AC5: the failure does not give the exit status 137: [$out]"
out="$(desk launch -- sh -c 'exit 3' 2>&1)" && fail "K14b AC5: a command that ended at once was not a failure"
echo "$out" | grep -q "launchd" && fail "K14b AC5: the launchd hint shows for an ordinary exit 3: [$out]"
[ -e "$SF" ] && { fail "K14b AC5: a launch that ended at once left a session file"; rm -f "$SF"; }

# ------------------------------------------------------------------ review fixes: planted state files, links, owners
proj; SF="$D/.ade/desk/session"; mkdir -p "$D/.ade/desk"
# F1: a committed app.log link to a file outside: never written through, never chmodded
echo keep > "$T/outside"; chmod 644 "$T/outside"; ln -s "$T/outside" "$D/.ade/desk/app.log"
ln -s "$T/outside-gi" "$D/.ade/desk/.gitignore"
desk launch -- sh -c 'echo through' >/dev/null 2>&1; desk stop >/dev/null 2>&1
[ "$(cat "$T/outside")" = keep ] || fail "F1: launch wrote through a planted app.log link"
[ "$(ls -l "$T/outside" | cut -c1-10)" = "-rw-r--r--" ] || fail "F1: launch chmodded a planted app.log link's target"
[ -e "$T/outside-gi" ] && fail "F1: launch wrote .gitignore through a planted link"
rm -rf "$D/.ade/desk"; mkdir -p "$D/.ade/desk"
# F1 + M2: a dangling session link: refused, never written through (which would orphan the app)
ln -s "$T/nowhere" "$SF"
out="$(desk launch -- sleep 68 2>&1)"; code=$?
[ $code = 3 ] || fail "F1: launch with a dangling session link was not refused (exit $code): [$out]"
[ -e "$T/nowhere" ] && fail "F1: launch wrote the session through a dangling link"
desk stop >/dev/null 2>&1; rm -f "$SF"
# F2: a planted session file is not trusted
sleep 69 & own=$!; sleep 0.1; ost="$(ps -o lstart= -p "$own" | sed 's/^ *//; s/ *$//')"
plant() { rm -f "$SF"; printf 'pid=%s\nstart=%s\ncmd=planted\ndisplay=\n' "$1" "$2" > "$SF"; chmod 600 "$SF"; }
plant "$own" "$ost"; chmod 666 "$SF"
out="$(desk click 1 1 2>&1)" && fail "F2: a group/other-writable session file was trusted"
echo "$out" | grep -q "session file" || fail "F2: a writable session file is not named as the reason: [$out]"
plant 1 "$(ps -o lstart= -p 1 | sed 's/^ *//; s/ *$//')"
out="$(desk click 1 1 2>&1)" && fail "F2: a session with pid 1 was accepted"
echo "$out" | grep -q "session file" || fail "F2: pid 1 is not refused as a bad session file: [$out]"
out="$(STUB_UID="$(id -u)" desk click 1 1 2>&1)" && fail "F2: a session with pid 1 was accepted (pid 1 shown as ours)"
echo "$out" | grep -q "no valid pid" || fail "F2: pid 1 shown as ours is not refused as no valid pid: [$out]"
plant "$own" "$ost"
out="$(STUB_UID=0 desk click 1 1 2>&1)" && fail "F2: a session whose pid is another user's process was trusted"
echo "$out" | grep -qi "another user" || fail "F2: another user's pid is not named as the reason: [$out]"
STUB_UID=0 desk stop >/dev/null 2>&1
kill -0 "$own" 2>/dev/null || fail "F2: desk stop killed a process of another user (a planted session)"
rm -f "$SF"
if ln /etc/hosts "$SF" 2>/dev/null; then   # a file someone else owns (a hard link; refused where links are protected)
  out="$(desk click 1 1 2>&1)" && fail "F2: a session file owned by another user was trusted"
  echo "$out" | grep -q "not yours" || fail "F2: a session file of another owner is not refused as not yours: [$out]"
  rm -f "$SF"
fi
kill "$own" 2>/dev/null
# F6: a launch command that holds a key: refused before it is recorded anywhere
out="$(desk launch -- sleep 67 "$gh" 2>&1)"; code=$?
[ $code = 3 ] || fail "F6: launch with a key in its command was not refused (exit $code)"
case "$out" in *"$gh"*) fail "F6: the launch refusal repeats the key" ;; esac
[ -e "$SF" ] && fail "F6: a launch with a key in its command wrote a session file"
grep -rqF "$gh" "$D/.ade" 2>/dev/null && fail "F6: the key was recorded under .ade/"
# M1: the app's descendants are the app: stop ends a child, and a child's window is drivable
desk launch -- sh -c 'sleep 72 & wait' >/dev/null 2>&1; pid="$(sed -n 's/^pid=//p' "$SF")"; sleep 0.2
kid="$(ps -A -o pid=,ppid= | awk -v p="$pid" '$2 == p { print $1 }' | head -1)"
[ -n "$kid" ] || fail "M1: the launched sh has no child"
: > "$LOG"
STUB_WIN="4343 10 10 300 200" STUB_WINPID="$kid" desk wait --timeout 2 >/dev/null 2>&1 || fail "M1: the child's window was not found"
STUB_WIN="4343 10 10 300 200" STUB_WINPID="$kid" desk click 5 5 >/dev/null 2>&1 && logged "cliclick [c:15,15]" \
  || fail "M1: a click in the child's window was not sent: [$(cat "$LOG")]"
desk stop >/dev/null 2>&1; sleep 0.3
[ -n "$kid" ] && kill -0 "$kid" 2>/dev/null && { fail "M1: desk stop left the app's child $kid running"; kill "$kid"; }
# M3: a link in .ade/evidence: refused, nothing written through it
desk launch -- sleep 73 >/dev/null 2>&1
mkdir -p "$T/evout"; mkdir -p "$D/.ade"; ln -s "$T/evout" "$D/.ade/evidence"
STUB_WIN="4242 100 200 800 600" desk shot --name linked >/dev/null 2>&1 && fail "M3: desk shot wrote into a linked .ade/evidence"
[ -z "$(ls -A "$T/evout")" ] || fail "M3: desk shot wrote through the .ade/evidence link"
rm -f "$D/.ade/evidence"
# F4: planted dangling links at the next shot's names and at .gitignore: never written through
ev="$D/.ade/evidence"; day="$(date -u +%Y-%m-%d)"; mkdir -p "$ev/$day"; ln -s "$T/ev-gi" "$ev/.gitignore"
now=$(date -u +%s)
for k in 0 1 2 3 4 5; do
  hms="$(python3 -I -c 'import sys, time; print(time.strftime("%H%M%S", time.gmtime(int(sys.argv[1]))))' $((now + k)))"
  ln -s "$T/ev-png-$k" "$ev/$day/$hms-planted.png"; ln -s "$T/ev-txt-$k" "$ev/$day/$hms-planted.txt"
done
STUB_WIN="4242 100 200 800 600" desk shot --name planted >/dev/null 2>&1 || fail "F4: desk shot failed beside planted links"
ls "$T"/ev-* >/dev/null 2>&1 && fail "F4: desk shot wrote through a planted link: [$(ls "$T"/ev-*)]"
desk stop >/dev/null 2>&1
# M4: a key spec over 60 characters is refused even when every part is valid
: > "$LOG"
desk launch -- sleep 74 >/dev/null 2>&1
STUB_WIN="4242 100 200 800 600" desk key "$(printf 'shift+%.0s' {1..10})a" >/dev/null 2>&1 && fail "M4: a 61-character key spec was not refused"
logged cliclick && fail "M4: cliclick ran for a 61-character key spec"
desk stop >/dev/null 2>&1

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
: > "$LOG"
out="$(desk check --ask 2>&1)" || fail "K14b AC6 (linux): desk check --ask with the tools present failed: [$out]"
logged "open " && fail "K14b AC6 (linux): desk check --ask opened something on Linux"
out="$(DISPLAY=:0 desk launch -- sh -c 'kill -9 $$' 2>&1)" && fail "K14b AC5 (linux): a launch killed at once was not a failure"
echo "$out" | grep -q "launchd" && fail "K14b AC5 (linux): the macOS launchd hint shows on Linux: [$out]"
out="$(desk launch -- sleep 66 2>&1)" || fail "linux: desk launch failed: [$out]"
for _ in 1 2 3 4 5 6 7 8 9 10; do logged "xvfb-run [-a]" && break; sleep 0.2; done   # the app starts in the background
logged "xvfb-run [-a]" || fail "linux: with no DISPLAY, launch did not run the app under xvfb-run: [$(cat "$LOG")]"
pid="$(sed -n 's/^pid=//p' "$D/.ade/desk/session")"
desk wait --timeout 3 >/dev/null 2>&1 || fail "linux: desk wait failed"
grep "^xdotool \[search\]" "$LOG" | grep -q "\[--pid\]" || fail "linux: wait did not search windows by pid"
: > "$LOG"
desk click 5 6 >/dev/null 2>&1 || fail "linux: desk click failed"
logged "xdotool [mousemove] [--sync] [35] [46]" || fail "AC5 (linux): xdotool did not get origin plus x and y: [$(cat "$LOG")]"
m="$(grep -n "\[mousemove\]" "$LOG" | head -1 | cut -d: -f1)"; w="$(grep -n "\[getwindowpid\]" "$LOG" | head -1 | cut -d: -f1)"
c="$(grep -n "^xdotool \[click\] \[1\]" "$LOG" | head -1 | cut -d: -f1)"
[ -n "$m" ] && [ -n "$w" ] && [ -n "$c" ] && [ "$m" -lt "$w" ] && [ "$w" -lt "$c" ] \
  || fail "F3 (linux): click did not move, check the window under the pointer, then click: [$(cat "$LOG")]"
: > "$LOG"
out="$(STUB_COVER=1 desk click 5 6 2>&1)" && fail "F3 (linux): desk click clicked through another app's window over the point"
echo "$out" | grep -qi "another app's window" || fail "F3 (linux): a covered click does not say why: [$out]"
grep -q "^xdotool \[click\]" "$LOG" && fail "F3 (linux): xdotool clicked on a covered point"
logged "xdotool [windowactivate] [--sync] [777]" || fail "AC4 (linux): click did not raise the window"
: > "$LOG"
desk key "ctrl+shift+t" >/dev/null 2>&1 && logged "xdotool [key] [--clearmodifiers] [--] [ctrl+shift+t]" || fail "linux: key: [$(cat "$LOG")]"
: > "$LOG"
desk type -- "-x \$y" >/dev/null 2>&1 && logged "xdotool [type] [--delay] [20] [--] [-x \$y]" || fail "linux: type: [$(cat "$LOG")]"
: > "$LOG"
desk shot --name lin >/dev/null 2>&1 || fail "linux: desk shot failed"
logged "import [-window] [777]" || fail "AC6 (linux): import did not capture window 777: [$(cat "$LOG")]"
grep "^import" "$LOG" | grep -q "root" && fail "AC6 (linux): import captured the root window"
# F5: import runs only once the window is raised and in front
: > "$LOG"
STUB_FRONT=other desk shot --name lin2 >/dev/null 2>&1 && fail "F5 (linux): desk shot captured with another window in front"
logged import && fail "F5 (linux): import ran with another window in front"
# M5: without import, scrot -u captures the focused window: raise comes first
NI="$T/noimport"; mkdir -p "$NI"
for c in bash sh git ps awk sed python3 date mkdir chmod rm cat head tr id grep sleep kill uname ls wc cut dirname env; do
  [ -e "$S/$c" ] && ln -sf "$S/$c" "$NI/$c" || ln -sf "$(command -v "$c")" "$NI/$c"
done
for c in xdotool scrot xvfb-run; do ln -sf "$S/$c" "$NI/$c"; done
: > "$LOG"
PATH="$NI" desk shot --name scr >/dev/null 2>&1 || fail "M5 (linux): desk shot with scrot failed: [$(cat "$LOG")]"
r="$(grep -n "\[windowactivate\]" "$LOG" | head -1 | cut -d: -f1)"; c="$(grep -n "^scrot" "$LOG" | head -1 | cut -d: -f1)"
[ -n "$r" ] && [ -n "$c" ] && [ "$r" -lt "$c" ] || fail "M5 (linux): scrot ran without raising the window first: [$(cat "$LOG")]"
logged import && fail "M5 (linux): import ran though it is not on PATH"
desk stop >/dev/null 2>&1

[ $rc = 0 ] && echo "desktop: ok"; exit $rc
