#!/bin/sh
# launch the quickshell bar; resolve i3 socket when i3 didn't export I3SOCK
if [ -z "$I3SOCK" ]; then
  I3SOCK=$(xprop -root -notype I3_SOCKET_PATH 2>/dev/null | sed 's/^[^=]*= *//; s/"//g')
  export I3SOCK
fi
exec quickshell -n -p "$HOME/.config/quickshell/polybar"
