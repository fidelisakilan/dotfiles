#!/usr/bin/env bash
# Notifications: dunstrc plus the current theme's colors.
#   notifications.sh          start dunst
#   notifications.sh reload   pick up a theme or config change
#   notifications.sh silence  turn notifications off or back on, and say which
dir=~/.config/hypr/dunst
if [[ ${1:-} == silence ]]; then
  dunstctl set-paused toggle
  [[ $(dunstctl is-paused) == true ]] && state=off || state=on
  exec notify-send -t 1500 -h string:x-dunst-stack-tag:silence "Notifications $state"
fi
if [[ ${1:-} != reload ]] && ! pidof dunst >/dev/null; then
  dunst -conf "$dir/dunstrc" &
  # busctl only looks; dunstctl would make D-Bus start a second dunst
  for _ in {1..20}; do busctl --user status org.freedesktop.Notifications >/dev/null 2>&1 && break; sleep 0.1; done
fi
dunstctl reload "$dir/dunstrc" ~/.local/state/theme/current/dunst.conf
wait
