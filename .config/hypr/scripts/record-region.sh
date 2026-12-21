#!/bin/bash
#
# Region recording toggle, bound to ALT+Print (hypr/hyprland.lua).
# First press selects a region with slurp and starts, second press stops.
# Output is an .mp4 in ~/Videos.
#
# Encodes with NVENC on the RTX 5070 via gpu-screen-recorder.
# Pass --audio to also record the default output device.

PIDFILE="${XDG_RUNTIME_DIR:-/tmp}/record-region.pid"
OUTDIR="$HOME/Videos"

if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
    # SIGINT lets the recorder finalize the container, anything else corrupts it
    kill -SIGINT "$(cat "$PIDFILE")"
    rm -f "$PIDFILE"
    notify-send "Aufnahme beendet" "Video gespeichert in $OUTDIR"
    exit 0
fi

if ! command -v gpu-screen-recorder >/dev/null; then
    notify-send -u critical "Aufnahme fehlgeschlagen" "gpu-screen-recorder ist nicht installiert"
    exit 1
fi

GEOMETRY=$(slurp -f "%wx%h+%x+%y") || exit 0

AUDIO=()
[ "$1" = "--audio" ] && AUDIO=(-a default_output -ac aac)

mkdir -p "$OUTDIR"
FILENAME="$OUTDIR/recording-$(date +%Y-%m-%d_%H-%M-%S).mp4"

gpu-screen-recorder -w region -region "$GEOMETRY" -k auto -f 60 -fm cfr \
    -fallback-cpu-encoding yes "${AUDIO[@]}" -o "$FILENAME" &
PID=$!
echo "$PID" > "$PIDFILE"

# the recorder exits right away when capture or encoder setup fails
sleep 0.5
if kill -0 "$PID" 2>/dev/null; then
    notify-send "Aufnahme gestartet" "Alt+Druck stoppt die Aufnahme"
else
    rm -f "$PIDFILE"
    notify-send -u critical "Aufnahme fehlgeschlagen" \
        "gpu-screen-recorder ist sofort beendet. Zum Debuggen einmal von Hand starten."
fi
