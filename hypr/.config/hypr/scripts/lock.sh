#!/usr/bin/env bash
# Lock the screen, unless it is locked already.
pidof hyprlock >/dev/null || exec hyprlock
