#!/usr/bin/env bash

# bar
quickshell -p "$HOME/.config/quickshell/kurukurubar" &

# session services (only what is actually installed)
swayidle -w \
    timeout 600 'systemctl suspend' &
udiskie &
nm-applet --indicator &
