#!/usr/bin/env bash
#
# /// Network ///
#
# Simple HTTP GET over bash's built-in /dev/tcp (no curl or wget needed).
#
#   ./network.sh [host] [path]
#
# /dev/tcp has no connect timeout and no IPv6-to-IPv4 fallback, so connect to
# an IPv4 address, or a broken IPv6 route makes it hang.

##
# @brief Print the raw HTTP/1.0 response (headers and body) of a GET request on port 80.
#
# @param host Host name to connect to (default: example.com).
# @param path Request path (default: /).
# @return 0 on success, 1 when the host cannot be resolved or connected to.
##
http_get() {
    local host=${1:-example.com} path=${2:-/} ip

    read -r ip _ < <(getent ahostsv4 "$host")
    [[ -n ${ip:-} ]] || { echo "cannot resolve $host" >&2; return 1; }

    exec 3<>"/dev/tcp/$ip/80" || return 1
    printf 'GET %s HTTP/1.0\r\nHost: %s\r\n\r\n' "$path" "$host" >&3
    timeout 10 cat <&3
    exec 3>&-
}

dns_resolve() {
    local host={1:?hostname required}
    local family=${2:-all}
    local result

    
}