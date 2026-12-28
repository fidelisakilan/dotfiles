#!/usr/bin/env bash
# Show the time, date and (on a laptop) battery as a notification.
body=$(date '+%A, %d %B')
for bat in /sys/class/power_supply/*; do
  # "Device" scope is a mouse or keyboard, not the computer
  [[ $(cat "$bat/type" 2>/dev/null) == Battery && $(cat "$bat/scope" 2>/dev/null) != Device ]] || continue
  body+=$'\n'"Battery $(<"$bat/capacity")% ($(<"$bat/status"))"
done
notify-send -t 4000 -h string:x-dunst-stack-tag:status "$(date '+%-I:%M %p')" "$body"
