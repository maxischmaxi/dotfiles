#!/usr/bin/env bash
# Fetches the usage of every account ai-usagebar knows and renders the status
# line into the cache. Run it by hand to force a refresh.

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/tmux-ai-usage"
OUT="$CACHE_DIR/status"

mkdir -p "$CACHE_DIR"
exec 9>"$CACHE_DIR/lock"
flock -n 9 || exit 0

option() {
  local value
  value=$(tmux show -gqv "$1" 2>/dev/null)
  printf '%s' "${value:-$2}"
}

number_option() {
  local value
  value=$(option "$1" "$2")
  [[ $value =~ ^[0-9]+$ ]] || value=$2
  printf '%s' "$value"
}

show_idle=false
[[ $(option @ai-usage-show-idle off) == "on" ]] && show_idle=true

json=$(timeout 60 ai-usagebar usage --json 2>/dev/null)
[[ -n $json ]] || exit 1

line=$(jq -r \
  --argjson warn "$(number_option @ai-usage-warn 70)" \
  --argjson crit "$(number_option @ai-usage-crit 90)" \
  --argjson max "$(number_option @ai-usage-max-metrics 3)" \
  --argjson show_idle "$show_idle" \
  --arg sep "$(option @ai-usage-separator ' │ ')" \
  --arg label_style "$(option @ai-usage-label-style bold)" \
  -f "$DIR/render.jq" <<<"$json") || exit 1

printf '%s\n' "$line" >"$OUT.tmp" && mv "$OUT.tmp" "$OUT"

tmux refresh-client -S 2>/dev/null
exit 0
