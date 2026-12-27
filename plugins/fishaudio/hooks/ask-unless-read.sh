#!/bin/bash
# PreToolUse hook for the fishaudio plugin's MCP server (story K15; Orgo's hook from K8, with Fish Audio's sets).
# Usage: bash ask-unless-read.sh <tool-name prefix>, the hook's JSON on stdin. A tool of this server whose name is on
# read-tools.txt (next to this script) gets no decision, so the project's own permission rules apply. Every other tool
# of this server, and any input this cannot read, gets "ask"; with prompts switched off (permission_mode
# bypassPermissions) such a tool gets "deny" instead. Tools of other servers get no decision. The question names the
# tool; for the tools Fish Audio marks as charging it says they spend Fish Audio credits, and for text_to_speech it
# ends with the text's size in UTF-8 bytes (1 credit each), never the text; for create_voice_clone it says to use only
# a voice you have the right to use. It never allows and makes no network call. It prints exactly one JSON object or
# nothing, whatever its helper prints. Needs bash and python3; hooks.json runs it through bash with onFailure "block".
prefix="${1:-}"; list="$(cd "$(dirname "$0")" && pwd)/read-tools.txt"
ask='{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"This tool could change something, and this hook could not read which tool it is; approve only if you asked for it."}}'
command -v python3 >/dev/null 2>&1 || { printf '%s\n' "$ask"; exit 0; }
helper="$(cat <<'PY'
import json, sys, unicodedata
prefix, path = sys.argv[1], sys.argv[2]
CHARGES = {"text_to_speech", "speech_to_text", "generate_sound_effect", "generate_image", "generate_image_edit",
           "generate_video", "studio_generate", "studio_perform", "studio_retake", "studio_export"}  # the list from Fish Audio
CLONES = {"create_voice_clone"}
def clean(s):
    # Tabs become spaces; control, format, surrogate, private-use and unassigned characters and line separators go.
    return "".join(" " if c == "\t" else c for c in s
                   if c == "\t" or (unicodedata.category(c)[0] != "C" and unicodedata.category(c) not in ("Zl", "Zp")))
try:
    data = json.loads(sys.stdin.read())
    name = data.get("tool_name")
    mode = data.get("permission_mode", "default")
except Exception:
    data = name = mode = None
if not isinstance(name, str) or not isinstance(mode, str) or not prefix:
    print("ASK"); sys.exit(0)
if not name.startswith(prefix):
    print("PASS"); sys.exit(0)  # another server: no decision
tool = name[len(prefix):]
try:
    reads = {l.split("#", 1)[0].strip() for l in open(path)} - {""}
except OSError:
    reads = set()
if tool in reads:
    print("PASS"); sys.exit(0)  # a read tool: no decision, the project rules apply
shown = clean(tool)[:80] or "A tool with no name"
why = f"{shown} is not on this plugin's read list"
if tool in CHARGES:
    why += "; it spends Fish Audio credits"
elif tool in CLONES:
    why += "; it makes a voice from a recording: only a voice you have the right to use"
else:
    why += ", so it may change something on Fish Audio"
if mode == "bypassPermissions":
    decision = "deny"
    why += ", and the session is in bypassPermissions mode, so no one would be asked; it is refused. Run it in a mode that prompts."
else:
    decision = "ask"
    why += "; approve only if you asked for it."
if tool == "text_to_speech":
    ti = data.get("tool_input")
    text = ti.get("text") if isinstance(ti, dict) else None
    why += (f" Text: {len(text.encode('utf-8', 'replace'))} UTF-8 bytes, 1 credit each." if isinstance(text, str)
            else " This hook could not read the text.")
print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": decision,
                                         "permissionDecisionReason": why}}))
PY
)"
out="$(python3 -I -c "$helper" "$prefix" "$list" 2>/dev/null)"; rc=$?
# Pass on only what this script expects from its helper: PASS (no decision) or one JSON line with a decision.
if [ "$rc" = 0 ] && [ "$out" = PASS ]; then exit 0; fi
case "$out" in
  *$'\n'*) ;;
  '{"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "ask", '*'}}'|\
  '{"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny", '*'}}')
    [ "$rc" = 0 ] && { printf '%s\n' "$out"; exit 0; } ;;
esac
printf '%s\n' "$ask"; exit 0
