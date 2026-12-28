#!/usr/bin/env bash
busctl --user --quiet --timeout=5 call local.Osd /local/Osd local.Osd ToggleClock
