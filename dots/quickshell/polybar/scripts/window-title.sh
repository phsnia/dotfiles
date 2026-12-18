#!/bin/sh
# active window title for the bar (X11/i3)
w=$(xprop -root _NET_ACTIVE_WINDOW | sed 's/.*# //')
[ -z "$w" ] || [ "$w" = "0x0" ] && exit 0
xprop -id "$w" _NET_WM_NAME 2>/dev/null | sed -n 's/^_NET_WM_NAME(UTF8_STRING) = "\(.*\)"$/\1/p'
