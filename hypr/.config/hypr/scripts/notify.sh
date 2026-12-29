#!/usr/bin/env bash
# Notification for a toggle or level: notify.sh <tag> <title> <detail>
# The tag replaces the previous one of its kind and needs a rule in dunstrc.
exec notify-send -t 1500 -h "string:x-dunst-stack-tag:$1" "$2" "$3"
