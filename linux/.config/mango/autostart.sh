#!/usr/bin/env bash

# bar
quickshell -p "$HOME/.config/quickshell/kurukurubar" &

# session services (only what is actually installed)
swayidle -w \
    timeout 1800 'swaylock -f' \
    before-sleep 'swaylock -f' &
udiskie &
nm-applet --indicator &
