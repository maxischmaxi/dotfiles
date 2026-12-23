#!/usr/bin/env bash
# SUPER+hjkl pressed in a terminal window (bound in hyprland.lua): move inside
# nvim first, then between tmux panes, and only at the edge hand the key back
# to Hyprland (navFallback in hyprland.lua).

key=$1
case $key in
  h) flag=-L edge=left ;;
  j) flag=-D edge=bottom ;;
  k) flag=-U edge=top ;;
  l) flag=-R edge=right ;;
  *) exit 1 ;;
esac

fallback() {
  hyprctl eval "navFallback('$key')" >/dev/null
  exit 0
}

# Ghostty runs as a single instance, so the window pid says nothing. The tmux
# client inside the focused window is the one reporting focus (focus-events).
client=$(tmux list-clients -f '#{m:*focused*,#{client_flags}}' -F '#{client_name}' 2>/dev/null | head -n1)
[[ -n $client ]] || fallback

is_vim='#{m/ri:(^|/)g?(view|l?n?vim?x?)(diff)?$,#{pane_current_command}}'
IFS='|' read -r pane at_edge zoomed vim server < <(
  tmux display-message -p -c "$client" \
    "#{pane_id}|#{pane_at_${edge}}|#{window_zoomed_flag}|${is_vim}|#{@nvim_server}"
)
[[ -n $pane ]] || fallback

# nvim publishes its server socket as a pane option (config.tmux_navigator)
# and answers 1 when it moved to another split.
if [[ $vim == 1 && -S $server ]]; then
  moved=$(timeout 0.5 nvim --server "$server" \
    --remote-expr "v:lua.require'config.tmux_navigator'.navigate('$key')" 2>/dev/null)
  [[ $moved == 1 ]] && exit 0
fi

# A zoomed pane looks like the only one, so it counts as the edge.
if [[ $at_edge == 1 || $zoomed == 1 ]]; then
  fallback
fi

tmux select-pane -t "$pane" "$flag"
