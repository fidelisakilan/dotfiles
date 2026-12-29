#!/usr/bin/env bash
# Make the next audio output the default, skipping ones with nothing plugged in.
current=$(pactl get-default-sink)
mapfile -t sinks < <(pactl -f json list sinks | jq -r '
  .[] | select((.ports | length) == 0 or any(.ports[]; .availability != "not available"))
  # Short names: the monitor in "... (HDMI) [Q27GAZDV]", else without "Analog Stereo"
  | [.name, (.description | (capture("\\[(?<monitor>.+)\\]$").monitor)
      // sub(" (Analog|Digital) Stereo.*$"; ""))] | @tsv')
(( ${#sinks[@]} )) || exit 0

next=0
for i in "${!sinks[@]}"; do
  [[ ${sinks[i]%%$'\t'*} == "$current" ]] && next=$(( (i + 1) % ${#sinks[@]} ))
done

pactl set-default-sink "${sinks[next]%%$'\t'*}"
"${0%/*}/notify.sh" audio "Audio output" "${sinks[next]#*$'\t'}"
