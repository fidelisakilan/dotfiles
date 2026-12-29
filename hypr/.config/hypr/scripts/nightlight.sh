#!/usr/bin/env bash
# Toggle between the day and evening temperature. The times and temperatures
# come from hyprsunset.conf: the first profile is the day, the second the
# evening. Its schedule takes over again at the next switch time.
conf=~/.config/hypr/hyprsunset.conf
state="${XDG_RUNTIME_DIR:-/tmp}/nightlight-toggled"   # "<on|off> <schedule period>"

setting() { sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\([0-9:]*\).*/\1/p" "$conf"; }
minutes() { echo $(( 10#${1%:*} * 60 + 10#${1#*:} )); }
{ read -r day_time; read -r night_time; } < <(setting time)
{ read -r day; read -r night; } < <(setting temperature)
if [[ -z $day_time || -z $night_time || -z $day || -z $night ]]; then
  notify-send "Night light" "hyprsunset.conf needs a day and an evening profile"
  exit 1
fi

now_min=$(minutes "$(date +%H:%M)")
day_min=$(minutes "$day_time") night_min=$(minutes "$night_time")
if (( now_min >= day_min && now_min < night_min )); then period="day-$(date +%F)" now=off
elif (( now_min < day_min )); then period="night-$(date -d yesterday +%F)" now=on
else period="night-$(date +%F)" now=on
fi
# An earlier toggle only counts until the schedule switches
read -r last_state last_period 2>/dev/null < "$state"
[[ $last_period == "$period" ]] && now=$last_state

if [[ $now == on ]]; then
  hyprctl hyprsunset temperature $day >/dev/null; now=off text="Off · ${day}K"
else
  hyprctl hyprsunset temperature $night >/dev/null; now=on text="On · ${night}K"
fi
echo "$now $period" > "$state"
"${0%/*}/notify.sh" nightlight "Night light" "$text"
