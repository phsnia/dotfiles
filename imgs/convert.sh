#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
COLOR_DIR="${HOME}/.config/color"

usage() {
    echo "Usage: $(basename "$0") <image> [palette]"
    echo ""
    echo "Convert an image using a color palette via lutgen."
    echo "Output: <name>-<palette>.<ext> in the same directory."
    echo ""
    echo "Arguments:"
    echo "  image    Path to source image"
    echo "  palette  Palette name (default: current default in apply.sh)"
    echo ""
    echo "Available palettes:"
    for f in "${COLOR_DIR}"/*.conf; do
        echo "  $(basename "${f%.conf}")"
    done
    exit 1
}

[[ $# -lt 1 ]] && usage

input="$1"
[[ ! -f "$input" ]] && echo "error: file not found: $input" && exit 1

name="${input%.*}"
ext="${input##*.}"

palette="${2:-monochrome}"
palette_file="${COLOR_DIR}/${palette}.conf"
[[ ! -f "$palette_file" ]] && echo "error: palette not found: $palette_file" && exit 1

colors=()
while IFS='=' read -r key val || [[ -n "$key" ]]; do
    key="${key// /}"
    [[ -z "$key" || "$key" == \#* ]] && continue
    val="${val// /}"
    val="${val#\#}"
    [[ -z "$val" || ! "$val" =~ ^[0-9a-fA-F]{6}$ ]] && continue
    colors+=("$val")
done < "$palette_file"

output="${name}-${palette}.${ext}"

echo "palette: $palette (${#colors[@]} colors)"
echo "input:   $input"
echo "output:  $output"

lutgen apply "$input" -o "$output" --level 16 -- "${colors[@]}"
