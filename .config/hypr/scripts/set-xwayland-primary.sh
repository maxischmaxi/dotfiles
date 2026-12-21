#!/usr/bin/env bash
# Setzt den RandR-Primary-Output in Xwayland auf den Samsung Odyssey
# (der linke Arbeits-Monitor).
#
# Hintergrund: raylib/GLFW-Spiele (z.B. ~/stuff/programming/minecraft)
# zentrieren ihr Fenster beim InitWindow auf dem Monitor, den GLFW als
# "primary" meldet. Ohne expliziten Primary ist das der Output mit der
# niedrigsten X-Position — der ASUS (DP-1, rechts) — und das Fenster
# "verschwindet" vom Monitor, an dem man arbeitet.
#
# Xwayland startet asynchron zum Hyprland-Autostart, daher Retry-Loop.
#
# The port name changes between boots, so it is looked up by description.
# Also runs after every Samsung relink: the mode change drops the primary.
for _ in $(seq 1 20); do
	output=$(hyprctl monitors -j | jq -r '.[] | select(.description | startswith("Samsung Electric Company Odyssey G81SF")) | .name')
	if [ -n "$output" ] && DISPLAY="${DISPLAY:-:0}" xrandr --output "$output" --primary 2>/dev/null; then
		exit 0
	fi
	sleep 0.5
done
exit 1
