#!/usr/bin/env bash
# Toggle "stay awake": no screensaver, no automatic lock. hypridle keeps
# running, so the screen still locks before suspend.
if systemctl --user -q is-active stay-awake; then
  systemctl --user stop stay-awake
  text="Stay awake off"
else
  systemd-run --user -q --collect --unit=stay-awake \
    systemd-inhibit --what=idle --who=stay-awake --why="Turned on by hand" sleep infinity
  text="Stay awake on"
fi
notify-send -t 1500 -h string:x-dunst-stack-tag:stay-awake "$text"
