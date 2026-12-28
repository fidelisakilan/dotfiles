#!/usr/bin/env bash
# Toggle night light. hyprsunset.conf holds the daily schedule, which takes
# over again at its next switch time.
night=4000
state="${XDG_RUNTIME_DIR:-/tmp}/nightlight-toggled"   # "<on|off> <schedule period>"

hour=$(date +%-H)
if (( hour >= 7 && hour < 18 )); then period="day-$(date +%F)" now=off
elif (( hour < 7 )); then period="night-$(date -d yesterday +%F)" now=on
else period="night-$(date +%F)" now=on
fi
# An earlier toggle only counts until the schedule switches
read -r last_state last_period 2>/dev/null < "$state"
[[ $last_period == "$period" ]] && now=$last_state

if [[ $now == on ]]; then
  hyprctl hyprsunset identity >/dev/null; now=off
else
  hyprctl hyprsunset temperature $night >/dev/null; now=on
fi
echo "$now $period" > "$state"
notify-send -t 1500 -h string:x-dunst-stack-tag:nightlight "Night light $now"
