#!/usr/bin/env bash
#
# dot.sh — Debian/Ubuntu system install: keep the apt packages in packages.conf installed and up to date.
#
# Built on the hmw bash library (bash/hmw/Kernel): core.sh, str.sh, cli.sh.
# Manifest: packages.conf, one [apt] section, one package per line.
# Lock:     packages.lock, "name=version" per package, written by update/lock.
#           Commit it: install reproduces it, prune removes what left the manifest.
#
#   ./dot.sh init | config | install | update | lock

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
KERNEL="$ROOT/../../bash/hmw/Kernel"
source "$KERNEL/core.sh"  # ok info warn die has_cmd require_file
source "$KERNEL/str.sh"   # str_trim
source "$KERNEL/cli.sh"   # cli_init cli_add cli_run
trap_errors

MANIFEST="$ROOT/packages.conf"
LOCK="$ROOT/packages.lock"
SUDO=""
(( EUID == 0 )) || SUDO="sudo"

# /// Manifest and lock ///

##
# @brief Print the package names of the [apt] section of a file, without comments.
#
# @param file File to read (a missing file prints nothing).
##
apt_list() {
    local file=$1 line in_apt=0
    [[ -f $file ]] || return 0
    while IFS= read -r line || [[ -n $line ]]; do
        line=$(str_trim "${line%%#*}")
        if [[ $line =~ ^\[([^][]+)\]$ ]]; then
            [[ ${BASH_REMATCH[1]} == apt ]] && in_apt=1 || in_apt=0
        elif (( in_apt )) && [[ -n $line ]]; then
            printf '%s\n' "$line"
        fi
    done < "$file"
}

# Locked version of a package, or nothing.
lock_get() {
    local line
    while IFS= read -r line; do
        [[ ${line%%=*} == "$1" ]] && printf '%s\n' "${line#*=}"
    done < <(apt_list "$LOCK")
    return 0
}

##
# @brief Rewrite the lock with the installed version of every listed package.
#
# Packages that left packages.conf but are still installed stay locked until pruned.
##
lock_write() {
    local pkg tmp
    tmp=$(mktemp "$LOCK.XXXXXX")
    {
        printf '[apt]\n'
        while IFS= read -r pkg; do
            ! apt_installed "$pkg" || printf '%s=%s\n' "$pkg" "$(apt_version "$pkg")"
        done < <(apt_list "$MANIFEST")
        while IFS= read -r pkg; do
            grep -qxF -- "$pkg" <(apt_list "$MANIFEST") || ! apt_installed "$pkg" ||
                printf '%s=%s\n' "$pkg" "$(apt_version "$pkg")"
        done < <(apt_list "$LOCK" | cut -d= -f1)
    } > "$tmp"
    mv -f "$tmp" "$LOCK"
    chmod 644 "$LOCK"
    ok "Wrote $LOCK"
}

# /// apt ///

apt_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'; }
apt_version() { dpkg-query -W -f='${Version}' "$1"; }

# Pinned install (apt-get pkg=version); falls back to the current version when it is gone from the repos.
apt_install() {
    if [[ -n ${2:-} ]] && $SUDO apt-get install -y "$1=$2"; then return 0; fi
    $SUDO apt-get install -y "$1"
}

# /// Commands ///

##
# @brief Install missing packages and prune removed ones, following the lock or not.
#
# With pin, missing packages are installed at their locked version and every
# listed package is compared with the lock: a difference only warns.
#
# @param pin 1 to follow packages.lock, 0 to install the latest.
##
sync() {
    local pin=$1 pkg want have extras
    has_cmd apt-get || die "This script supports apt-based systems (Debian/Ubuntu) only."
    $SUDO apt-get update

    mapfile -t extras < <(comm -23 <(apt_list "$LOCK" | cut -d= -f1 | sort -u) <(apt_list "$MANIFEST" | sort -u))
    if (( ${#extras[@]} )); then
        info "Removing package(s) no longer in packages.conf: ${extras[*]}"
        for pkg in "${extras[@]}"; do
            ! apt_installed "$pkg" || $SUDO apt-get purge -y "$pkg" || warn "failed to remove $pkg"
        done
    fi

    while IFS= read -r pkg; do
        want=""
        (( pin )) && want=$(lock_get "$pkg")
        if ! apt_installed "$pkg"; then
            info "Installing $pkg${want:+ ($want)}"
            apt_install "$pkg" "$want" || { warn "failed to install $pkg"; continue; }
        fi
        (( pin )) || continue
        have=$(apt_version "$pkg")
        if [[ -z $want ]]; then
            warn "$pkg ($have) is not in packages.lock; run './dot.sh lock'"
        elif [[ $have != "$want" ]]; then
            warn "$pkg is $have, packages.lock wants $want"
        fi
    done < <(apt_list "$MANIFEST")
}

##
# @brief Install the tools dot.sh itself needs (sudo, curl) when missing.
#
# These are bootstrap tools, so they are not listed in packages.conf or packages.lock.
##
init() {
    has_cmd apt-get || die "This script supports apt-based systems (Debian/Ubuntu) only."
    if (( EUID != 0 )) && ! has_cmd sudo; then
        die "sudo is missing; run as root: su -c 'apt-get install -y sudo'"
    fi
    $SUDO apt-get update
    $SUDO apt-get install -y curl ca-certificates
    ok "Done."
}

##
# @brief Point /usr/local/bin/{tailscale,tailscaled} at mise's current binaries.
#
# mise keeps every version in its own folder, so the path changes on each
# upgrade. The systemd unit and sudo use the stable /usr/local/bin links
# instead. Returns 0 when a link changed, 1 when nothing did (or mise has none).
##
tailscale_link() {
    local bin src cur changed=1
    has_cmd mise || return 1
    for bin in tailscale tailscaled; do
        src=$(mise which "$bin" 2>/dev/null) && [[ -x $src ]] || continue
        cur=$(readlink "/usr/local/bin/$bin" 2>/dev/null || true)
        [[ $cur == "$src" ]] && continue
        $SUDO ln -sfn "$src" "/usr/local/bin/$bin"
        changed=0
    done
    return "$changed"
}

##
# @brief Configure tailscaled under systemd; nothing is downloaded.
#
# Packages from apt/pacman ship their own unit. For a mise binary the unit is
# written once and runs the stable /usr/local/bin/tailscaled link, which
# update (and this command) re-point after an upgrade. Then the service is
# enabled and started.
##
config() {
    local bin
    has_cmd systemctl || die "systemd is required."
    # A masked unit (symlink to /dev/null) cannot be written or started.
    if [[ $(systemctl is-enabled tailscaled 2>/dev/null) == masked ]]; then
        info "Unmasking tailscaled"
        $SUDO systemctl unmask tailscaled
    fi
    tailscale_link || true
    if ! systemctl cat tailscaled.service >/dev/null 2>&1; then
        if [[ -L /usr/local/bin/tailscaled ]]; then bin=/usr/local/bin/tailscaled
        else bin=$(command -v tailscaled) || die "tailscaled not found; install tailscale first."
        fi
        info "Writing /etc/systemd/system/tailscaled.service ($bin)"
        $SUDO tee /etc/systemd/system/tailscaled.service >/dev/null <<UNIT
[Unit]
Description=Tailscale node agent
Wants=network-pre.target
After=network-pre.target NetworkManager.service systemd-resolved.service

[Service]
ExecStartPre=$bin --cleanup
ExecStart=$bin --state=/var/lib/tailscale/tailscaled.state --socket=/run/tailscale/tailscaled.sock --port=41641
ExecStopPost=$bin --cleanup
Restart=on-failure
Type=notify
RuntimeDirectory=tailscale
RuntimeDirectoryMode=0755
StateDirectory=tailscale
StateDirectoryMode=0700
CacheDirectory=tailscale
CacheDirectoryMode=0750

[Install]
WantedBy=multi-user.target
UNIT
        $SUDO systemctl daemon-reload
    fi
    $SUDO systemctl enable --now tailscaled
    ok "Done. Join the tailnet with: sudo tailscale up"
}

##
# @brief Install what packages.lock says (versions that differ only warn); the lock is not changed.
##
install() {
    sync 1
    ok "Done."
}

##
# @brief Install missing packages, prune removed ones, upgrade the listed ones, then rewrite the lock.
##
update() {
    local pkgs=() pkg
    sync 0
    while IFS= read -r pkg; do
        ! apt_installed "$pkg" || pkgs+=("$pkg")
    done < <(apt_list "$MANIFEST")
    if (( ${#pkgs[@]} )); then
        info "Upgrading packages"
        $SUDO apt-get install -y --only-upgrade "${pkgs[@]}"
    fi
    # mise may have moved tailscale to a new folder: re-point the links and restart.
    if [[ -L /usr/local/bin/tailscaled ]] && tailscale_link; then
        info "tailscale binary changed; restarting tailscaled"
        $SUDO systemctl try-restart tailscaled
    fi
    lock_write
    ok "Done."
}

main() {
    require_file "$MANIFEST"

    cli_init "dot.sh" "0.2.0" "Debian system install (apt packages listed in packages.conf)."
    cli_add init    "Install the tools dot.sh needs: sudo, curl" init
    cli_add config  "Configure tailscaled under systemd (no download)" config
    cli_add install "Install the versions in packages.lock (a mismatch only warns)" install
    cli_add update  "Install missing, prune removed, upgrade, then rewrite packages.lock" update
    cli_add lock    "Rewrite packages.lock from what is installed now" lock_write
    cli_run "$@"
}

main "$@"
