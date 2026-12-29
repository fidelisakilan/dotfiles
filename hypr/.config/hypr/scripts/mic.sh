#!/usr/bin/env bash
# Mute or unmute the microphone and say which.
source=@DEFAULT_AUDIO_SOURCE@
wpctl set-mute $source toggle
if [[ $(wpctl get-volume $source) == *MUTED* ]]; then text=Muted; else text=On; fi
exec "${0%/*}/notify.sh" mic Microphone $text
