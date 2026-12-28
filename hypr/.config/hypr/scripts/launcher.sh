#!/usr/bin/env bash
# App launcher in the current theme. Run again to close it.
pkill -x fuzzel && exit
exec fuzzel --config="$HOME/.local/state/theme/current/fuzzel.ini"
