#!/usr/bin/env bash
# App launcher in the current dark/light theme. Run again to close it.
pkill -x fuzzel && exit
mode=$(cat ~/.config/hypr/.theme 2>/dev/null || echo dark)
exec fuzzel --config="$HOME/.config/hypr/fuzzel/$mode.ini"
