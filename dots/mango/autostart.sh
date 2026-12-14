#!/usr/bin/env bash

# hand the session env to systemd, then restart the screencast portal that may have
# failed to find the display before this (OBS screen capture needs it)
dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP \
    && { systemctl --user reset-failed xdg-desktop-portal-wlr; systemctl --user restart xdg-desktop-portal-wlr; } &

# bar
quickshell -p "$HOME/.config/quickshell/kurukurubar" &

# session services (only what is actually installed)
swayidle -w \
    timeout 600 'systemctl suspend' &
udiskie &
nm-applet --indicator &
