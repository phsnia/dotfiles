#!/usr/bin/env bash
# Simple HTTP GET over bash's built-in /dev/tcp (no curl or wget needed).
#
#   ./network.sh [host] [path]
#
# /dev/tcp has no connect timeout and no IPv6-to-IPv4 fallback, so connect to
# an IPv4 address, or a broken IPv6 route makes it hang.

HOST=${1:-example.com}
URL_PATH=${2:-/}

read -r IP _ < <(getent ahostsv4 "$HOST")
[[ -n ${IP:-} ]] || { echo "cannot resolve $HOST" >&2; exit 1; }

exec 3<>"/dev/tcp/$IP/80" || exit 1

printf 'GET %s HTTP/1.0\r\nHost: %s\r\n\r\n' "$URL_PATH" "$HOST" >&3

timeout 10 cat <&3

exec 3>&-
