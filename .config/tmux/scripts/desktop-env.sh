#!/bin/bash
# Pins the tmux environment to the local desktop, so panes opened over ssh
# (phone) still use the clipboard and browser of this machine.

desktop="DISPLAY WAYLAND_DISPLAY XAUTHORITY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE"
remote="SSH_CONNECTION SSH_CLIENT SSH_TTY"

# Hyprland exports its variables to systemd on login
while IFS='=' read -r name value; do
  [[ " $desktop " == *" $name "* && -n $value ]] && tmux set-environment -g "$name" "$value"
done < <(systemctl --user show-environment 2>/dev/null)

for name in $remote; do
  tmux set-environment -gu "$name"
done

# Drop session overrides left by an earlier attach
while read -r session; do
  for name in $desktop XDG_SESSION_DESKTOP XDG_SESSION_TYPE $remote; do
    tmux set-environment -t "$session" -u "$name"
  done
done < <(tmux list-sessions -F '#{session_id}' 2>/dev/null)
exit 0
