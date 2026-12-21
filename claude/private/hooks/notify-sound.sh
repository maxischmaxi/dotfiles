#!/usr/bin/env bash
# Plays the chime when the main session stops or waits for the user.
# Silent for subagents and headless (sdk) sessions.

SOUND="$HOME/claude/sounds/claude-done.mp3"
STAMP_DIR="${XDG_RUNTIME_DIR:-/tmp}/claude-notify-sound"

input=$(cat)

# subagents and teammates carry an agent_id
if [ -n "$(jq -r '.agent_id // empty' <<<"$input" 2>/dev/null)" ]; then
    exit 0
fi

case "${CLAUDE_CODE_ENTRYPOINT-}" in
sdk*) exit 0 ;;
esac

# debounce per session: several events can fire for the same prompt
session=$(jq -r '.session_id // empty' <<<"$input" 2>/dev/null | tr -cd 'A-Za-z0-9_-')
if [ -z "$session" ]; then
    session=$(printf '%s' "${CLAUDE_CONFIG_DIR:-default}" | cksum | cut -d' ' -f1)
fi
mkdir -p "$STAMP_DIR"
STAMP="$STAMP_DIR/$session"

now=$(date +%s)
last=$(cat "$STAMP" 2>/dev/null)
case "$last" in
'' | *[!0-9]*) last=0 ;;
esac
if [ $((now - last)) -lt 3 ]; then
    exit 0
fi
echo "$now" >"$STAMP"

# drop stamps of sessions that ended long ago
find "$STAMP_DIR" -type f -mmin +60 -delete 2>/dev/null

# native pipewire client; the timeout guards against a hung audio server
timeout 5 pw-play "$SOUND" >/dev/null 2>&1 || true
