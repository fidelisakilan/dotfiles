#!/usr/bin/env bash
# Show the time, date and (on a laptop) battery with osd.sh.
text=$(date '+%m/%d/%Y %I:%M:%S %p')
for bat in /sys/class/power_supply/*; do
  # "Device" scope is a mouse or keyboard, not the computer
  [[ $(cat "$bat/type" 2>/dev/null) == Battery && $(cat "$bat/scope" 2>/dev/null) != Device ]] || continue
  text+=$'\n'"Battery $(<"$bat/capacity")% ($(<"$bat/status"))"
done
~/.config/hypr/scripts/osd.sh "$text" 4000
