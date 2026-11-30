#!/usr/bin/env bash
# Prints the cached usage line and starts a background refresh when one is due.
# tmux runs this on every status redraw, so it must stay cheap.

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/tmux-ai-usage"
OUT="$CACHE_DIR/status"
STAMP="$CACHE_DIR/last-attempt"

interval=$(tmux show -gqv @ai-usage-interval 2>/dev/null)
[[ $interval =~ ^[0-9]+$ ]] || interval=300

printf -v now '%(%s)T' -1
last_attempt=$(stat -c %Y "$STAMP" 2>/dev/null || echo 0)

if (( now - last_attempt >= interval )); then
  mkdir -p "$CACHE_DIR"
  touch "$STAMP"
  setsid -f "$DIR/refresh.sh" >/dev/null 2>&1 </dev/null
fi

[[ -r $OUT ]] || exit 0

line=$(<"$OUT")
last_success=$(stat -c %Y "$OUT" 2>/dev/null || echo 0)

# mark numbers that could not be refreshed for a while
if [[ -n $line ]] && (( now - last_success > interval * 3 )); then
  line+=" #[fg=red]?#[default]"
fi

printf '%s\n' "$line"
