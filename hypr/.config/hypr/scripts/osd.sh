#!/usr/bin/env bash
busctl --user --quiet --auto-start=no --timeout=1 call local.Osd /local/Osd local.Osd Show sui -- "$1" "${2:-1500}" "${3:--1}"
