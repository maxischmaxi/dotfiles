#!/bin/bash

# Save or restore the width of the focused window, per window class and
# workspace. Ported from omarchy-hyprland-window-width.
#
# Usage: window-width.sh save|restore

set -euo pipefail

STATE_DIR="$HOME/.local/state/hypr-window-widths"

action=${1:-}
if [[ $action != "save" && $action != "restore" ]]; then
  echo "Usage: window-width.sh save|restore" >&2
  exit 1
fi

notify() {
  notify-send -a Hyprland -t 2500 "$1" "${2:-}"
}

window_width() {
  hyprctl clients -j | jq -er --arg address "$1" '.[] | select(.address == $address) | .size[0]'
}

resize_width_by() {
  hyprctl dispatch "hl.dsp.window.resize({ window = \"address:$1\", x = $2, y = 0, relative = true })" >/dev/null
}

active=$(hyprctl activewindow -j)
key=$(jq -r '[.class, .initialClass, .title] | map(select(. != null and . != "")) | first // empty' <<<"$active")
workspace=$(jq -r '.workspace.id // empty' <<<"$active")
address=$(jq -r '.address // empty' <<<"$active")
[[ -n $key && -n $workspace && -n $address ]] || exit 1

filename="workspace-${workspace}-${key}"
filename=${filename//\//_}
filename=${filename//$'\n'/_}
state_file="$STATE_DIR/$filename.width"

if [[ $action == "save" ]]; then
  width=$(jq -er '.size[0]' <<<"$active")
  mkdir -p "$STATE_DIR"
  # temp file + rename, so a half-written file never gets read back
  tmp=$(mktemp "$STATE_DIR/.width.XXXXXX")
  printf '%s\n' "$width" >"$tmp"
  mv "$tmp" "$state_file"
  notify "Width saved" "$key on workspace $workspace: ${width}px"
  exit 0
fi

if [[ ! -f $state_file ]]; then
  notify "No saved width" "$key on workspace $workspace"
  exit 1
fi

width=$(<"$state_file")
[[ $width =~ ^[0-9]+$ ]] || exit 1

current=$(window_width "$address")
((current == width)) && exit 0

# In a tiled layout a positive delta grows or shrinks the window depending on
# which side of the split it sits on. Probe once to learn the direction.
direction=""
for probe in 10 -10; do
  resize_width_by "$address" "$probe"
  next=$(window_width "$address")
  if ((next != current)); then
    (((next - current) * probe > 0)) && direction=1 || direction=-1
    current=$next
    break
  fi
done

# Width did not move either way: the window fills its row.
[[ -n $direction ]] || exit 1

# The layout rounds and clamps, so close in over a few steps.
for _ in {1..6}; do
  delta=$((width - current))
  ((delta == 0)) && break
  resize_width_by "$address" $((delta * direction))
  next=$(window_width "$address")
  ((next == current)) && break
  current=$next
done
