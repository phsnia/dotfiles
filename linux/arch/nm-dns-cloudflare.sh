#!/bin/sh
# NetworkManager dispatcher: force Cloudflare DNS on every new connection.
#
# Install:
#   sudo install -m 755 linux/arch/nm-dns-cloudflare.sh \
#        /etc/NetworkManager/dispatcher.d/50-dns-cloudflare
#
# NetworkManager passes the interface as $1 and the event as $2.
# On every connect, if the profile doesn't already use these servers, they are
# written into the saved profile (persists across reboots) and applied live.

set -u

dns4="1.1.1.1,1.0.0.1"
dns6="2606:4700:4700::1111,2606:4700:4700::1001"

[ "${2:-}" = "up" ] || exit 0
[ -n "${CONNECTION_ID:-}" ] || exit 0

# Only real uplinks; leave VPN, docker0, loopback and bridges alone.
type=$(nmcli -g connection.type connection show "$CONNECTION_ID" 2>/dev/null) || exit 0
case "$type" in
    802-3-ethernet|802-11-wireless|gsm|cdma) ;;
    *) exit 0 ;;
esac

# Already configured: stop here so reconnects don't loop.
[ "$(nmcli -g ipv4.dns connection show "$CONNECTION_ID" 2>/dev/null)" = "$dns4" ] && exit 0

nmcli connection modify "$CONNECTION_ID" \
    ipv4.dns "$dns4" ipv4.ignore-auto-dns yes \
    ipv6.dns "$dns6" ipv6.ignore-auto-dns yes || exit 0

# Push it to the running connection without a full reconnect where possible.
nmcli device reapply "$1" >/dev/null 2>&1 ||
    nmcli connection up "$CONNECTION_ID" >/dev/null 2>&1
