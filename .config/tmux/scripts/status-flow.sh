#!/usr/bin/env bash
# Right-hand status segments that wrap onto extra status lines when the
# client is too narrow.
#
# status-flow.sh <line> <client width> <free width on line 0> [client session status]
#
# Line 0 keeps as many segments from the end as fit next to the window list,
# the rest flows onto lines 1.. (status-format[1..]). The line 0 call also
# sets the session's `status` to the number of lines its clients need.

export LC_ALL=C.UTF-8

line=$1 width=$2 free=$3 client=$4 session=$5 current=$6
[[ $line =~ ^[0-9]+$ && $width =~ ^-?[0-9]+$ && $free =~ ^-?[0-9]+$ ]] || exit 0

SCRIPTS="$HOME/.config/tmux/scripts"
AI_STATUS="$HOME/dotfiles/tmux-ai-usage/scripts/status.sh"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/tmux-status-flow"
TTL=3     # seconds the gathered segments are reused across lines and clients
MAX_LINES=5
SEP=' │ '

mkdir -p "$CACHE_DIR"

# gather: one segment per line into the cache, empty ones dropped
gather() {
  local ai sep part battery
  sep=$(tmux show -gqv @ai-usage-separator)
  sep=${sep:-$SEP}
  ai=$("$AI_STATUS" 2>/dev/null)
  battery=$("$SCRIPTS/battery.sh" 2>/dev/null)
  battery=${battery#│ }
  {
    while [[ -n $ai ]]; do
      part=${ai%%"$sep"*}
      printf '%s\n' "$part"
      [[ $ai == *"$sep"* ]] && ai=${ai#*"$sep"} || ai=
    done
    printf '%s\n' "$battery"
    "$SCRIPTS/vpn.sh" 2>/dev/null
    "$SCRIPTS/sysstat.sh" 2>/dev/null
  } >"$CACHE_DIR/segments.tmp" && mv "$CACHE_DIR/segments.tmp" "$CACHE_DIR/segments"
}

# visible width of a tmux format string: styles stripped, ## is one #
visible_width() {
  local s=$1
  while [[ $s =~ ^(.*)'#['[^]]*']'(.*)$ ]]; do
    s=${BASH_REMATCH[1]}${BASH_REMATCH[2]}
  done
  s=${s//'##'/'#'}
  printf '%d' "${#s}"
}

{
  flock 9
  printf -v now '%(%s)T' -1
  stamp=$(stat -c %Y "$CACHE_DIR/segments" 2>/dev/null || echo 0)
  (( now - stamp < TTL )) || gather
} 9>"$CACHE_DIR/lock"

segs=() widths=()
while IFS= read -r seg; do
  w=$(visible_width "$seg")
  (( w > 0 )) || continue
  segs+=("$seg")
  widths+=("$w")
done <"$CACHE_DIR/segments"

n=${#segs[@]}
sep_w=${#SEP}

# line 0: the longest tail that fits, one column kept as padding
start=$n used=1
while (( start > 0 )); do
  add=${widths[start - 1]}
  (( start < n )) && (( add += sep_w ))
  (( used + add <= free )) || break
  (( used += add, start-- ))
done

# lines 1..: the rest, greedy
lines=()
cur= used=0
for (( i = 0; i < start; i++ )); do
  add=${widths[i]}
  [[ -n $cur ]] && (( add += sep_w ))
  if [[ -n $cur ]] && (( used + add + 1 > width )); then
    lines+=("$cur")
    cur= used=0 add=${widths[i]}
  fi
  cur+="${cur:+$SEP}${segs[i]}#[default]"
  (( used += add ))
done
[[ -n $cur ]] && lines+=("$cur")

if (( line == 0 )); then
  out=
  for (( i = start; i < n; i++ )); do
    out+="${out:+$SEP}${segs[i]}#[default]"
  done
  printf '%s \n' "$out"
else
  printf '%s \n' "${lines[line - 1]}"
fi

(( line == 0 )) && [[ -n $client && -n $session ]] || exit 0

# the session shows as many lines as its narrowest client needs
need=$(( 1 + ${#lines[@]} ))
(( need > MAX_LINES )) && need=$MAX_LINES
key=${client//[^A-Za-z0-9]/_}
printf '%s\n' "$need" >"$CACHE_DIR/lines-$key"

want=1
while IFS= read -r c; do
  [[ -n $c ]] || continue
  read -r v 2>/dev/null <"$CACHE_DIR/lines-${c//[^A-Za-z0-9]/_}" || continue
  [[ $v =~ ^[0-9]+$ ]] && (( v > want )) && want=$v
done < <(tmux list-clients -t "$session" -F '#{client_name}' 2>/dev/null)

(( want == 1 )) && want=on
[[ $current == "$want" ]] || tmux set -t "$session" status "$want"
exit 0
