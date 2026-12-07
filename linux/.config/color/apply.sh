#!/usr/bin/env bash
#
# Render the palette into every component's color file.
#
#   apply.sh                 # render the default palette (tokyo-night)
#   apply.sh gruvbox         # render ~/.config/color/gruvbox.conf
#   apply.sh --no-reload     # render without reloading the running WM
#
# Templates live in templates/*.tpl and use @key@ placeholders. Output goes to
# generated/ (gitignored), which the configs include or point at.

set -euo pipefail

readonly DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

reload=1
name=""
for arg in "$@"; do
    case "$arg" in
        --no-reload) reload=0 ;;
        *) name="$arg" ;;
    esac
done
readonly NAME="${name:-monochrome}"
readonly PALETTE="$DIR/$NAME.conf"
readonly OUT="$DIR/generated"

if [[ ! -f "$PALETTE" ]]; then
    echo "palette not found: $PALETTE" >&2
    exit 1
fi

keys=()
vals=()
errors=0
while IFS='=' read -r key val || [[ -n "$key" ]]; do
    [[ -z "$key" || "$key" == \#* ]] && continue
    if [[ ! "$val" =~ ^#[0-9a-fA-F]{6}$ ]]; then
        echo "invalid color: $key=$val (expected #RRGGBB)" >&2
        errors=$((errors + 1))
    fi
    keys+=("@$key@")
    vals+=("$val")
    keys+=("@${key}_nohash@")
    vals+=("${val#\#}")
done <"$PALETTE"
if ((errors)); then
    echo "$errors invalid color(s) in $PALETTE" >&2
    exit 1
fi

mkdir -p "$OUT"
count=0
for tpl in "$DIR"/templates/*.tpl; do
    dest="$OUT/$(basename "${tpl%.tpl}")"
    tmp="$dest.tmp"
    cp "$tpl" "$tmp"
    for i in "${!keys[@]}"; do
        sed -i "s|${keys[$i]}|${vals[$i]}|g" "$tmp"
    done
    leftover=$(grep -noP '@[a-z_]+@' "$tmp" || true)
    if [[ -n "$leftover" ]]; then
        echo "unresolved placeholders in $(basename "$tpl"):" >&2
        echo "$leftover" | sed 's/^/  /' >&2
        rm -f "$tmp"
        errors=$((errors + 1))
        continue
    fi
    mv "$tmp" "$dest"
    count=$((count + 1))
done

if ((errors)); then
    echo "$errors template(s) failed" >&2
    exit 1
fi

echo "rendered $count files from $NAME"

if ((reload)); then
    # swaymsg does not auto-discover; SWAYSOCK can be stale or missing.
    sock="${SWAYSOCK:-$(ls "${XDG_RUNTIME_DIR:-}"'/sway-ipc.'*.sock 2>/dev/null | head -n1)}"
    if [[ -n "$sock" ]] && swaymsg -s "$sock" -t get_version >/dev/null 2>&1; then
        swaymsg -s "$sock" reload >/dev/null
    elif i3-msg -t get_version >/dev/null 2>&1; then
        i3-msg reload >/dev/null
    fi
    # waybar re-reads config/style on SIGUSR2.
    pkill -USR2 -x waybar 2>/dev/null || true
fi
