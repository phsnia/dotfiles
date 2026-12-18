#!/usr/bin/env bash
# Build the docgen binary into ~/.local/bin and regenerate API.md.
set -euo pipefail
cd "$(dirname "$0")"
bun install --frozen-lockfile
mkdir -p "$HOME/.local/bin"
bun build docgen.ts --compile --outfile "$HOME/.local/bin/docgen"
"$HOME/.local/bin/docgen" generate cli.ts docgen.ts > API.md.tmp
mv API.md.tmp API.md
