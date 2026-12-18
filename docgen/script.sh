#!/usr/bin/env bash
# Build the docgen binary into ~/.local/bin.
set -euo pipefail
cd "$(dirname "$0")"
bun install --frozen-lockfile
mkdir -p "$HOME/.local/bin"
bun build docgen.ts --compile --outfile "$HOME/.local/bin/docgen"
