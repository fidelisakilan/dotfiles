#!/usr/bin/env bash
# Make the next audio output the default, skipping ones with nothing plugged in.
current=$(pactl get-default-sink)
mapfile -t sinks < <(pactl -f json list sinks | jq -r '
  .[] | select((.ports | length) == 0 or any(.ports[]; .availability != "not available"))
  | [.name, .description] | @tsv')
(( ${#sinks[@]} )) || exit 0

next=0
for i in "${!sinks[@]}"; do
  [[ ${sinks[i]%%$'\t'*} == "$current" ]] && next=$(( (i + 1) % ${#sinks[@]} ))
done

pactl set-default-sink "${sinks[next]%%$'\t'*}"
notify-send -t 1500 -h string:x-dunst-stack-tag:audio "Audio output" "${sinks[next]#*$'\t'}"
