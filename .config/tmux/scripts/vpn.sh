#!/usr/bin/env bash
# WireGuard hub indicator for the tmux status line.
# Green: tunnel up and hub answers, yellow: tunnel up but hub silent,
# red: tunnel down. The ping runs in the background and is cached.

IFACE=${VPN_IFACE:-wg-hub}
HUB=${VPN_HUB:-10.77.0.1}
INTERVAL=30 # seconds between pings

ICON=$'\U000f0582' # nf-md-vpn
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/tmux-vpn"

if [[ ! -e /sys/class/net/$IFACE ]]; then
  printf '#[fg=red]%s off#[default]\n' "$ICON"
  exit 0
fi

printf -v now '%(%s)T' -1
last=$(stat -c %Y "$CACHE" 2>/dev/null || echo 0)
if (( now - last >= INTERVAL )); then
  mkdir -p "${CACHE%/*}"
  touch "$CACHE"
  setsid -f sh -c '
    if ping -c 1 -W 2 -I "$1" "$2" >/dev/null 2>&1; then r=up; else r=down; fi
    [ "$(cat "$3" 2>/dev/null)" = "$r" ] || { echo "$r" >"$3"; tmux refresh-client -S; }
  ' sh "$IFACE" "$HUB" "$CACHE" >/dev/null 2>&1 </dev/null
fi

case $(<"$CACHE") in
  up) printf '#[fg=green]%s vpn#[default]\n' "$ICON" ;;
  down) printf '#[fg=yellow]%s vpn?#[default]\n' "$ICON" ;;
  *) printf '%s vpn#[default]\n' "$ICON" ;;
esac
