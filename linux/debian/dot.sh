#!/usr/bin/env bash
#
# dot.sh — Debian/Ubuntu bootstrap: keep the packages in packages.conf installed and up to date.
#
# Built on the hmw bash library (bash/hmw/Kernel): core.sh, str.sh, cli.sh.
# Manifest: packages.conf, INI-style sections [apt] [pacstall] [flatpak] [mise] [curl].
# Lock:     packages.lock, "name=version" per package, written by update/lock.
#           Commit it: install reproduces it, prune removes what left the manifest.
#
#   ./dot.sh init | install | update | lock

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
KERNEL="$ROOT/../../bash/hmw/Kernel"
source "$KERNEL/core.sh"  # ok info warn die has_cmd require_cmd require_file
source "$KERNEL/str.sh"   # str_trim
source "$KERNEL/cli.sh"   # cli_init cli_add cli_run
trap_errors

MANIFEST="$ROOT/packages.conf"
LOCK="$ROOT/packages.lock"
SECTIONS=(apt pacstall flatpak mise curl)
SUDO=""
(( EUID == 0 )) || SUDO="sudo"
CURL_STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dot-curl"

# /// Manifest and lock ///

# Package name of a manifest entry. Entries are a package name, optionally
# followed by a space-separated argument (for example the install script URL
# in [curl]).
entry_name() { printf '%s\n' "${1%%[[:space:]]*}"; }

##
# @brief Print the entries of one [section] of an INI-style file, without comments.
#
# @param file File to read (a missing file prints nothing).
# @param section Section name.
##
section_list() {
    local file=$1 section=$2 line current=""
    [[ -f $file ]] || return 0
    while IFS= read -r line || [[ -n $line ]]; do
        line=$(str_trim "${line%%#*}")
        if [[ $line =~ ^\[([^][]+)\]$ ]]; then
            current=${BASH_REMATCH[1]}
        elif [[ -n $line && $current == "$section" ]]; then
            printf '%s\n' "$line"
        fi
    done < "$file"
}

##
# @brief Print the locked version of a package, or nothing when it is not locked.
#
# @param section Section name.
# @param pkg Package name.
##
lock_get() {
    local line
    while IFS= read -r line; do
        [[ ${line%%=*} == "$2" ]] && printf '%s\n' "${line#*=}"
    done < <(section_list "$LOCK" "$1")
    return 0
}

##
# @brief Rewrite the lock file with the installed version of every listed package.
#
# Packages that left packages.conf but are still installed stay locked until pruned.
##
lock_write() {
    local s pkg tmp
    tmp=$(mktemp "$LOCK.XXXXXX")
    for s in "${SECTIONS[@]}"; do
        printf '[%s]\n' "$s"
        section_usable "$s" || continue
        while IFS= read -r pkg; do
            if "${s}_installed" "$pkg"; then printf '%s=%s\n' "$(entry_name "$pkg")" "$("${s}_version" "$pkg")"; fi
        done < <(section_list "$MANIFEST" "$s")
        # Unlisted but still installed: keep locked so the next update can prune it.
        while IFS= read -r pkg; do
            grep -qxF -- "$pkg" <(section_list "$MANIFEST" "$s" | while IFS= read -r entry; do entry_name "$entry"; done) || ! "${s}_installed" "$pkg" ||
                printf '%s=%s\n' "$pkg" "$("${s}_version" "$pkg")"
        done < <(section_list "$LOCK" "$s" | cut -d= -f1)
    done > "$tmp"
    mv -f "$tmp" "$LOCK"
    chmod 644 "$LOCK"
    ok "Wrote $LOCK"
}

# /// apt ///

apt_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'; }
apt_version() { dpkg-query -W -f='${Version}' "$1"; }
apt_setup() { $SUDO apt-get update; }
# Pinned install (apt-get pkg=version); falls back to the current version when it is gone from the repos.
apt_install() {
    if [[ -n ${2:-} ]] && $SUDO apt-get install -y "$1=$2"; then return 0; fi
    $SUDO apt-get install -y "$1"
}
apt_remove() { $SUDO apt-get purge -y "$1"; }
apt_upgrade() { $SUDO apt-get install -y --only-upgrade "$@"; }

# /// pacstall ///

pacstall_installed() { pacstall -Ci "$1" >/dev/null 2>&1; }
pacstall_version() { sed -n 's/^_version="\(.*\)"$/\1/p' "/var/lib/pacstall/metadata/$1"; }
pacstall_remove() { pacstall -P -R "$1"; }

pacstall_setup() {
    has_cmd pacstall && return 0
    info "Installing pacstall"
    bash -c "$(curl -fsSL https://pacstall.dev/q/install)"
    hash -r
}

# pacstall has no version flag: always the repo's current pacscript.
pacstall_install() { pacstall -P -I "$1"; }

# pacstall's upgrade calls `stty -g`, so it needs a TTY.
pacstall_upgrade() {
    if [[ -t 0 ]]; then
        pacstall -P -Up
    elif has_cmd script; then
        script -qec "pacstall -P -Up" /dev/null
    else
        warn "pacstall upgrade requires a TTY; skipping"
    fi
}

# /// flatpak ///

flatpak_installed() { flatpak info --user "$1" >/dev/null 2>&1; }
flatpak_version() { flatpak info --user --show-commit "$1"; }
flatpak_remove() { flatpak uninstall -y --user "$1"; }
flatpak_upgrade() { flatpak update -y --user "$@"; }

flatpak_setup() {
    has_cmd flatpak || return 0
    flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
}

# Pins to the locked commit when there is one; keeps the latest if the pin fails.
flatpak_install() {
    flatpak install -y --user flathub "$1"
    [[ -z ${2:-} ]] || flatpak update -y --user --commit="$2" "$1" || true
}

# /// mise (tools, e.g. node@lts) ///

mise_installed() { mise where "$1" >/dev/null 2>&1; }
mise_version() { local d; d=$(mise where "$1"); printf '%s\n' "${d##*/}"; }
mise_remove() { mise unuse -g "$1"; }
mise_upgrade() { mise upgrade "$@"; }

mise_setup() {
    if ! has_cmd mise; then
        info "Installing mise"
        curl -fsSL https://mise.run | sh
        export PATH="$HOME/.local/bin:$PATH"
    fi
    has_cmd mise || warn "mise is not on PATH yet; add ~/.local/bin to PATH"
}

# Pins to the locked version when there is one; falls back to the manifest entry.
mise_install() {
    if [[ -n ${2:-} ]] && mise use -g "${1%%@*}@$2"; then return 0; fi
    mise use -g "$1"
}

# /// curl (install scripts, manifest entry: name URL [uninstall command]) ///
#
# The uninstall command is saved under ~/.local/state/dot-curl at install time
# so prune can remove the package after it leaves packages.conf.

curl_installed() { has_cmd "$(entry_name "$1")"; }
curl_version() {
    local name
    name=$(entry_name "$1")
    "$name" --version 2>/dev/null | head -n1 || true
}
curl_upgrade() {
    local entry
    for entry in "$@"; do curl_install "$entry"; done
}

curl_install() {
    local name url uninstall state
    read -r name url uninstall <<< "$1"
    if [[ -z ${url:-} ]]; then
        warn "curl: $name has no install URL in packages.conf"
        return 1
    fi
    info "Installing curl package: $name"
    curl -fsSL "$url" | sh
    state="$CURL_STATE_DIR/$name"
    mkdir -p "$CURL_STATE_DIR"
    if [[ -n ${uninstall:-} ]]; then
        printf '%s\n' "$uninstall" > "$state"
    else
        rm -f "$state"
    fi
}

curl_remove() {
    local name state cmd
    name=$(entry_name "$1")
    state="$CURL_STATE_DIR/$name"
    if [[ ! -s $state ]]; then
        warn "curl: no uninstall command recorded for $name; remove it manually"
        return 1
    fi
    cmd=$(cat "$state")
    info "Removing curl package: $name"
    if ! sh -c "$cmd"; then
        warn "curl: uninstall command failed for $name"
        return 1
    fi
    if curl_installed "$name"; then
        warn "curl: $name is still installed after its uninstall command"
        return 1
    fi
    rm -f "$state"
}

# /// Sections ///

##
# @brief Check that the tool behind a section is available, warning when it is not.
#
# @param section Section name.
##
section_usable() {
    has_cmd "${1/#apt/apt-get}" || { warn "$1 is not available on PATH; run './dot.sh init'; skipping"; return 1; }
}

##
# @brief Uninstall packages recorded in the lock but no longer listed in packages.conf.
#
# @param section Section name.
##
prune_section() {
    local section=$1 pkg extras
    mapfile -t extras < <(comm -23 <(section_list "$LOCK" "$section" | cut -d= -f1 | sort -u) <(section_list "$MANIFEST" "$section" | while IFS= read -r entry; do entry_name "$entry"; done | sort -u))
    (( ${#extras[@]} )) || return 0
    section_usable "$section" || return 0

    info "Removing $section package(s) no longer in packages.conf: ${extras[*]}"
    for pkg in "${extras[@]}"; do
        if "${section}_installed" "$pkg"; then
            "${section}_remove" "$pkg" || warn "$section: failed to remove $pkg"
        fi
    done
}

##
# @brief Install the listed packages of a section that are missing.
#
# With pin, missing packages are installed at their locked version, and every
# listed package is compared with the lock: a difference only warns.
#
# @param section Section name.
# @param pin 1 to follow the lock, 0 to install the latest.
##
install_section() {
    local section=$1 pin=$2 pkg name want have
    section_usable "$section" || return 0

    while IFS= read -r pkg; do
        name=$(entry_name "$pkg")
        want=""
        (( pin )) && want=$(lock_get "$section" "$name")
        if ! "${section}_installed" "$pkg"; then
            info "Installing $section package: $name${want:+ ($want)}"
            "${section}_install" "$pkg" "$want"
        fi
        (( pin )) || continue
        have=$("${section}_version" "$pkg")
        if [[ -z $want ]]; then
            warn "$section: $name ($have) is not in packages.lock; run './dot.sh lock'"
        elif [[ $have != "$want" ]]; then
            warn "$section: $name is $have, packages.lock wants $want"
        fi
    done < <(section_list "$MANIFEST" "$section")
}

##
# @brief Upgrade the listed packages of a section that are installed.
#
# @param section Section name.
##
upgrade_section() {
    local section=$1 pkg listed installed=()
    mapfile -t listed < <(section_list "$MANIFEST" "$section")
    section_usable "$section" || return 0

    for pkg in "${listed[@]}"; do
        ! "${section}_installed" "$pkg" || installed+=("$pkg")
    done
    (( ${#installed[@]} )) || return 0
    info "Upgrading $section packages"
    "${section}_upgrade" "${installed[@]}"
}

# /// Commands ///

##
# @brief Install missing packages and prune removed ones, following the lock or not.
#
# @param pin 1 to follow packages.lock, 0 to install the latest.
##
sync() {
    local s
    has_cmd apt-get || die "This script supports apt-based systems (Debian/Ubuntu) only."
    apt_setup
    install_section apt "$1" # provides flatpak
    for s in "${SECTIONS[@]}"; do prune_section "$s"; done
    for s in flatpak pacstall mise; do install_section "$s" "$1"; done
}

##
# @brief Install the tools dot.sh itself needs (sudo, curl, flatpak, pacstall, mise) when missing.
#
# These are bootstrap tools, so they are not listed in packages.conf or packages.lock.
##
init() {
    touch ~/.bashrc
    PATH_BASHRC="~/dotfiles/linux/.bashrc"
    STRING="[ -f \"$PATH_BASHRC\" ] && source \"$PATH_BASHRC\""

    grep -qxF "$STRING" ~/.bashrc || echo "$STRING" >> ~/.bashrc

    local missing=() tool
    has_cmd apt-get || die "This script supports apt-based systems (Debian/Ubuntu) only."
    (( EUID == 0 )) || has_cmd sudo || die "sudo is missing; run as root: su -c './dot.sh init'"

    for tool in sudo curl flatpak; do has_cmd "$tool" || missing+=("$tool"); done
    if (( ${#missing[@]} )); then
        info "Installing ${missing[*]}"
        apt_setup
        $SUDO apt-get install -y "${missing[@]}"
    fi
    flatpak_setup
    pacstall_setup
    mise_setup
    ok "Done."
}

##
# @brief Install what packages.lock says (versions that differ only warn); the lock is not changed.
##
install() {
    sync 1
    ok "Done."
}

##
# @brief Install missing packages, prune removed ones, upgrade everything, then rewrite the lock.
##
update() {
    local s
    sync 0
    for s in "${SECTIONS[@]}"; do upgrade_section "$s"; done
    lock_write
    ok "Done."
}

main() {
    require_file "$MANIFEST"

    cli_init "dot.sh" "0.1.0" "Debian dotfiles bootstrap (packages listed in packages.conf)."
    cli_add init    "Install the tools dot.sh needs: sudo, curl, flatpak, pacstall, mise" init
    cli_add install "Install the versions in packages.lock (a mismatch only warns)" install
    cli_add update  "Install missing, prune removed, upgrade, then rewrite packages.lock" update
    cli_add lock    "Rewrite packages.lock from what is installed now" lock_write
    cli_run "$@"
}

main "$@"
