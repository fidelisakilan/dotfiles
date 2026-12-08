#!/usr/bin/env bash
# Screenshot: select a region (or click a window), save + copy, then notify.
# Clicking the notification opens the image in satty for annotation.
#   screenshot.sh          region -> file + clipboard + notification
#   screenshot.sh output   whole focused monitor -> file + clipboard + notification
#   screenshot.sh clip     region -> clipboard only, no file
mode="${1:-region}"
dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
mkdir -p "$dir"
file="$dir/screenshot-$(date +%Y%m%d-%H%M%S).png"

# visible windows as clickable rectangles for slurp
windows() {
    local ws
    ws=$(hyprctl -j monitors | jq -r '[.[].activeWorkspace.id] | join(",")')
    hyprctl -j clients | jq -r --arg ws "$ws" \
        '.[] | select(.workspace.id as $w | ($ws | split(",") | map(tonumber)) | index($w)) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"'
}
# selection colors follow the current Catppuccin mode: blue border like the windows
colors="$HOME/.config/quickshell/themes/$(cat "$HOME/.config/hypr/.theme" 2>/dev/null || echo dark)/colors.toml"
color() { sed -n "s/^$1 = \"#\(.*\)\"/\1/p" "$colors"; }
pick() { windows | slurp -b "$(color darker_background)88" -c "$(color blue)ff" -s 00000000 -w 2; }

case "$mode" in
    output)
        mon=$(hyprctl -j monitors | jq -r '.[] | select(.focused) | .name')
        grim -o "$mon" "$file" || exit 1 ;;
    clip)
        geom=$(pick) || exit 0
        grim -g "$geom" - | wl-copy
        notify-send -u low "󰄀  Screenshot copied"
        exit 0 ;;
    *)
        geom=$(pick) || exit 0
        grim -g "$geom" "$file" || exit 1 ;;
esac

wl-copy < "$file"

# wait for a click in the background so the keybind returns immediately
(
    action=$(notify-send -a Screenshot -i "$file" -t 8000 \
        -A default=Edit "Screenshot saved & copied" "Click to annotate")
    [[ $action == default ]] && satty --filename "$file" \
        --output-filename "$file" \
        --early-exit \
        --actions-on-enter save-to-clipboard \
        --save-after-copy \
        --copy-command wl-copy
) &
disown
