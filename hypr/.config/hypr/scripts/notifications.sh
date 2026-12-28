#!/usr/bin/env bash
# Notifications: dunstrc plus the current dark/light colors.
#   notifications.sh          start dunst
#   notifications.sh reload   pick up a theme or config change
dir=~/.config/hypr/dunst
mode=$(cat ~/.config/hypr/.theme 2>/dev/null || echo dark)
if [[ ${1:-} != reload ]] && ! pidof dunst >/dev/null; then
  dunst -conf "$dir/dunstrc" &
  # busctl only looks; dunstctl would make D-Bus start a second dunst
  for _ in {1..20}; do busctl --user status org.freedesktop.Notifications >/dev/null 2>&1 && break; sleep 0.1; done
fi
dunstctl reload "$dir/dunstrc" "$dir/$mode.conf"
wait
