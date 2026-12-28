#!/usr/bin/env bash
# Screensaver: random tte effects over ASCII art in a fullscreen terminal.
#   screensaver.sh        open it (hypridle does this)
#   screensaver.sh play   what runs inside that terminal
# Any key, mouse movement or loss of focus ends it. After LOCK_AFTER seconds
# it locks the screen itself: its window opening counts as activity, which
# restarts hypridle's own lock timer.
LOCK_AFTER=150
dir=~/.config/hypr
class=shell.screensaver   # hyprland.lua has a window rule for this

if [[ ${1:-} != play ]]; then
  command -v tte >/dev/null || exit 0
  pidof hyprlock >/dev/null && exit 0
  pgrep -f -- "--class=$class" >/dev/null && exit 0
  exec ghostty --class=$class --confirm-close-surface=false --scrollbar=never \
    --window-padding-x=0 --window-padding-y=0 --window-padding-balance=true \
    -e "$dir/scripts/screensaver.sh" play
fi

host=$(</proc/sys/kernel/hostname)
art="$dir/screensaver/$host.txt"
[[ -f $art ]] || art="$dir/screensaver/default.txt"

# silver: Fedora blue fading to white, with only the effects that keep to it
blue=51a2da white=ffffff
effects=(
  "beams --beam-gradient-stops $white $blue"
  "decrypt --ciphertext-colors $blue $white"
  "expand"
  "pour --starting-color $white"
  "print"
  "randomsequence"
  "rain --rain-colors $blue $white"
  "scattered"
  "slice"
  "slide"
  "spray"
  "waves --wave-gradient-stops $blue $white $blue"
  "wipe"
)

cursor_hidden() { hyprctl eval "hl.config({ cursor = { invisible = $1 } })" >/dev/null 2>&1; }
in_focus() { hyprctl activewindow -j | jq -e --arg c $class '.class == $c' >/dev/null 2>&1; }
finish() {
  trap - EXIT
  cursor_hidden false
  pkill -P $$ -x tte
  pkill -f -- "--class=$class"
  exit 0
}
trap finish EXIT INT TERM HUP QUIT

printf '\033]11;rgb:00/00/00\007'   # black background
printf '\033[?1003h'                # report mouse movement as input
cursor_hidden true
for _ in {1..20}; do in_focus && break; sleep 0.1; done
# Opening the window sends a fake mouse move; throw that away
sleep 1
while read -rsn1 -t 0.05; do :; done

SECONDS=0
while true; do
  if [[ $host == silver ]]; then
    read -ra effect <<<"${effects[RANDOM % ${#effects[@]}]}"
    effect+=(--final-gradient-stops $blue $white --final-gradient-direction vertical)
  else
    effect=(--random-effect --exclude-effects dev_worm)
  fi
  tte -i "$art" --frame-rate 120 --canvas-width 0 --canvas-height 0 --reuse-canvas \
    --anchor-canvas c --anchor-text c --no-eol --no-restore-cursor "${effect[@]}" &
  tte_pid=$!
  while kill -0 $tte_pid 2>/dev/null; do
    if read -rsn1 -t 1 || ! in_focus; then finish; fi
    if (( SECONDS >= LOCK_AFTER )); then
      # Started by Hyprland, so closing this terminal doesn't end the lock
      hyprctl dispatch "hl.dsp.exec_cmd('$dir/scripts/lock.sh')" >/dev/null
      sleep 1
      finish
    fi
  done
done
