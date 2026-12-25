#!/usr/bin/env bash
# Copy every skill in .agents/skills to ~/.agents/skills and ~/.claude/skills. Never deletes:
# same-named files are overwritten, extra files already in the destination stay.
# A skill is a dir holding SKILL.md, at depth 1 or 2 (Lang/<name>).
set -euo pipefail

src="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/skills"

find "$src" -mindepth 2 -maxdepth 3 -name SKILL.md | while read -r f; do
    dir="$(dirname "$f")"
    name="$(basename "$dir")"
    for dest in "$HOME/.agents/skills" "$HOME/.claude/skills"; do
        mkdir -p "$dest/$name"
        cp -r "$dir/." "$dest/$name/"
    done
    echo "synced $name"
done
