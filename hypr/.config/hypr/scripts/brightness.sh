#!/usr/bin/env bash
# Brightness of the focused display, shown as a notification: brightness.sh +5 | -5 | 100
# Laptop panel: brightnessctl. External monitor: ddcutil, over the video cable.
[[ ${1:-} =~ ^([+-]?)([0-9]+)$ ]] || { echo "usage: ${0##*/} +N|-N|N" >&2; exit 1; }
sign=${BASH_REMATCH[1]} amount=${BASH_REMATCH[2]}

# ddcutil is slow; drop key repeats that arrive while a change is running
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/brightness.lock"
flock -n 9 || exit 0

show() {
  [[ $1 ]] && notify-send -t 1500 -h string:x-dunst-stack-tag:brightness -h "int:value:$1" "Brightness $1%"
}

monitor=$(hyprctl monitors -j | jq -r '.[] | select(.focused).name')

if [[ $monitor == eDP-* ]]; then
  case $sign in
    +) brightnessctl -q -c backlight set "+$amount%" ;;
    -) brightnessctl -q -c backlight -n1 set "$amount%-" ;;
    *) brightnessctl -q -c backlight set "$amount%" ;;
  esac
  show "$(brightnessctl -m -c backlight | awk -F, '{ print $4 + 0; exit }')"
  exit
fi

# Finding the monitor's bus takes a while, so remember it until logout
cache="${XDG_RUNTIME_DIR:-/tmp}/brightness-bus-$monitor"
[[ -s $cache ]] || ddcutil detect --brief | awk -v m="$monitor" '
  /I2C bus:/ { sub(/.*i2c-/, ""); bus = $0 }
  /DRM connector:/ && $NF ~ ("^card[0-9]+-" m "$") { print bus }' > "$cache"
bus=$(<"$cache")
[[ $bus ]] || { rm -f "$cache"; echo "$monitor: no brightness control found" >&2; exit 1; }

# 10 is the standard code for brightness
ddcutil --bus "$bus" --skip-ddc-checks --noverify setvcp 10 $sign "$amount" || { rm -f "$cache"; exit 1; }
# Prints "VCP 10 C <current> <max>"
show "$(ddcutil --bus "$bus" --skip-ddc-checks --brief getvcp 10 | awk '$5 { printf "%.0f", $4 * 100 / $5 }')"
