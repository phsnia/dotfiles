#!/usr/bin/env bash
#
# sqld.sh — run the sqld CLI in Docker.
#
#   ./sqld.sh --help
#   ./sqld.sh --version
#
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/../../bash/hmw/Kernel/core.sh"
trap_errors

require_cmd docker

# No arguments would start a second server.
(( $# )) || set -- --help

tty=()
[[ -t 0 && -t 1 ]] && tty=(-it)

image=ghcr.io/tursodatabase/libsql-server:latest
if [[ $(docker inspect -f '{{.State.Running}}' libsql 2>/dev/null) == true ]]; then
    exec docker exec "${tty[@]}" libsql sqld "$@"
fi
exec docker run --rm "${tty[@]}" --entrypoint sqld "$image" "$@"
