#!/usr/bin/env bash
# Battery levels of mouse and headset for the tmux status line.
# tmux runs this on every status redraw, so the result is cached.

INTERVAL=600 # seconds between refreshes
RETRY=60     # refresh sooner while the headset could not be read
WARN=30
CRIT=15

ICON_MOUSE=$'\U000f037d'   # nf-md-mouse
ICON_HEADSET=$'\U000f02cb' # nf-md-headphones
ICON_CHARGING=$'\U000f140b' # nf-md-lightning_bolt

CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/tmux-battery"

# the cache file's mtime is its expiry time, --refresh skips the cache
printf -v now '%(%s)T' -1
if [[ $1 != --refresh && -r $CACHE ]]; then
  expires=$(stat -c %Y "$CACHE" 2>/dev/null)
  if [[ $expires =~ ^[0-9]+$ ]] && (( now < expires )) && cat "$CACHE" 2>/dev/null; then
    exit 0
  fi
fi

# read_file <path>: prints the content, empty when the device just vanished
read_file() {
  local value=
  [[ -r $1 ]] && read -r value <"$1" 2>/dev/null
  printf '%s' "$value"
}

# segment <icon> <level> <charging 0|1>
segment() {
  local style=default bolt=
  if (( $3 )); then
    bolt=$ICON_CHARGING
  elif (( $2 <= CRIT )); then
    style='fg=red'
  elif (( $2 <= WARN )); then
    style='fg=yellow'
  fi
  printf '%s #[%s]%s%%#[default]%s' "$1" "$style" "$2" "$bolt"
}

parts=()
ttl=$INTERVAL

# mouse: Logitech HID++ battery from the kernel
for dir in /sys/class/power_supply/hidpp_battery_*; do
  level=$(read_file "$dir/capacity")
  [[ $level =~ ^[0-9]+$ ]] || continue
  # a sleeping mouse keeps its last level, a never-seen one reports 0
  [[ $(read_file "$dir/online") == 1 ]] || (( level > 0 )) || continue
  charging=0
  [[ $(read_file "$dir/status") == Charging ]] && charging=1
  parts+=("$(segment "$ICON_MOUSE" "$level" "$charging")")
  break
done

# headset: no kernel battery device, ask the dongle
read -r state level < <(timeout 5 headsetcontrol -o json 2>/dev/null |
  jq -r 'first(.devices[] | select(.battery != null)) | .battery | "\(.status) \(.level)"' 2>/dev/null)
[[ $level =~ ^[0-9]+$ ]] || state= # missing tools or an unusable answer
case $state in
  BATTERY_AVAILABLE) parts+=("$(segment "$ICON_HEADSET" "$level" 0)") ;;
  BATTERY_CHARGING) parts+=("$(segment "$ICON_HEADSET" "$level" 1)") ;;
  *) ttl=$RETRY ;; # switched off or read error
esac

line=
(( ${#parts[@]} )) && line="│ ${parts[*]}"

# a failed cache write must not cost the status line its segment
{
  mkdir -p "${CACHE%/*}" &&
    printf '%s\n' "$line" >"$CACHE.tmp" &&
    touch -d "@$((now + ttl))" "$CACHE.tmp" &&
    mv "$CACHE.tmp" "$CACHE"
} 2>/dev/null || rm -f "$CACHE.tmp" 2>/dev/null

printf '%s\n' "$line"
exit 0
