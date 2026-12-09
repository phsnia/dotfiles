#!/bin/sh
# Pick a color palette from a fuzzel list, then apply it.
# Bound to $mod+Shift+t and reachable from the launcher as "Color Theme".

dir="${XDG_CONFIG_HOME:-$HOME/.config}/color"

choice=$(
    printf '%s\n' "$dir"/*.conf |
        xargs -n1 basename |
        sed 's/\.conf$//' |
        fuzzel --dmenu --config "$dir/generated/fuzzel.ini" --prompt 'theme: '
) || exit 0

[ -n "$choice" ] || exit 0
"$dir/apply.sh" "$choice"
