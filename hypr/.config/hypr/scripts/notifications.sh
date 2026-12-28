#!/usr/bin/env bash
# Notifications: dunstrc plus the current theme's colors.
#   notifications.sh          start dunst
#   notifications.sh reload   pick up a theme or config change (clears open ones)
#   notifications.sh silence  turn notifications off or back on, and say which
conf=~/.config/hypr/dunst/dunstrc
theme=~/.local/state/theme/current/dunst.conf
if [[ ${1:-} == silence ]]; then
  dunstctl set-paused toggle
  [[ $(dunstctl is-paused) == true ]] && state=off || state=on
  exec notify-send -t 1500 -h string:x-dunst-stack-tag:silence "Notifications $state"
fi

# busctl only looks; dunstctl would make D-Bus start a dunst without our config
owner() { busctl --user status org.freedesktop.Notifications 2>/dev/null | sed -n 's/^PID=//p'; }
paused=false
[[ -n $(owner) ]] && paused=$(dunstctl is-paused)

# Restart, never "dunstctl reload": dunst 1.13.2 can crash on that with
# notifications open. Retry in case D-Bus starts its own dunst in between.
for _ in {1..5}; do
  systemctl --user stop dunst.service 2>/dev/null
  pkill -x -u "$UID" dunst
  for _ in {1..20}; do pidof dunst >/dev/null || break; sleep 0.05; done
  cat "$conf" "$theme" | setsid -f dunst -conf - >/dev/null 2>&1
  for _ in {1..40}; do pid=$(owner); [[ -n $pid ]] && break; sleep 0.05; done
  if [[ -n $pid ]] && tr '\0' ' ' <"/proc/$pid/cmdline" | grep -q -- '-conf -'; then
    [[ $paused == true ]] && dunstctl set-paused true
    exit 0
  fi
done
echo "notifications.sh: could not start dunst with $conf" >&2
exit 1
