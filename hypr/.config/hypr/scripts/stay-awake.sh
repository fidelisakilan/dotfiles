#!/usr/bin/env bash
# Toggle "stay awake": no screensaver, no automatic lock. hypridle keeps
# running, so the screen still locks before suspend.
if systemctl --user -q is-active stay-awake; then
  systemctl --user stop stay-awake
  text=Off
else
  systemd-run --user -q --collect --unit=stay-awake \
    systemd-inhibit --what=idle --who=stay-awake --why="Turned on by hand" sleep infinity
  text=On
fi
"${0%/*}/notify.sh" stay-awake "Stay awake" $text
