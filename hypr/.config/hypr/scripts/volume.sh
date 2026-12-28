#!/usr/bin/env bash
# Volume of the current output, shown with osd.sh: volume.sh 5%+ | 5%- | mute
sink=@DEFAULT_AUDIO_SINK@
case ${1:-} in
  mute) wpctl set-mute $sink toggle ;;
  *%[+-]) wpctl set-mute $sink 0; wpctl set-volume -l 1 $sink "$1" ;;
  *) echo "usage: ${0##*/} N%+|N%-|mute" >&2; exit 1 ;;
esac

read -r _ level muted < <(wpctl get-volume $sink)   # "Volume: 0.51 [MUTED]"
percent=$(awk -v l="$level" 'BEGIN { printf "%.0f", l * 100 }')
[[ $muted ]] && title="󰝟 muted" || title="󰕾 $percent%"
~/.config/hypr/scripts/osd.sh "$title" 1500 "$percent"
