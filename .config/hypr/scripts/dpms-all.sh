#!/bin/bash

# Switch every monitor on or off, one at a time: the global dpms dispatcher
# crashes Hyprland 0.57.1. Monitors already in the wanted state are skipped.

action="${1:-}"
case "$action" in
  on) want=true ;;
  off) want=false ;;
  *) echo "usage: dpms-all.sh on|off" >&2; exit 1 ;;
esac

hyprctl monitors -j | jq -r --argjson want "$want" '.[] | select(.dpmsStatus != $want) | .name' |
  while read -r name; do
    hyprctl dispatch "hl.dsp.dpms({action=\"$action\", monitor=\"$name\"})" >/dev/null
  done
