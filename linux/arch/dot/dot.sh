#!/usr/bin/env bash
#
# dot.sh — Arch Linux bootstrap: keep the packages in packages.conf installed and up to date.
#
# Built on the hmw bash library (bash/hmw/Kernel): core.sh, str.sh, cli.sh.
# Manifest: packages.conf, INI-style sections [pacman] [aur] [flatpak] [mise].
# Lock:     packages.lock, "name=version" per package, written by update/lock.
#           Commit it: install warns when a version differs, prune removes what left the manifest.
#           Arch keeps no old versions, so pacman and aur packages cannot be pinned.
#
#   ./dot.sh init | install | update | lock

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
KERNEL="$ROOT/../../../bash/hmw/Kernel"
source "$KERNEL/core.sh"  # ok info warn die has_cmd require_cmd require_file
source "$KERNEL/str.sh"   # str_trim
source "$KERNEL/cli.sh"   # cli_init cli_add cli_run
trap_errors

MANIFEST="$ROOT/packages.conf"
LOCK="$ROOT/packages.lock"
SECTIONS=(pacman aur flatpak mise)
SUDO=""
(( EUID == 0 )) || SUDO="sudo"

# /// Manifest and lock ///

# Package name of a manifest entry: its first word.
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

# /// pacman ///

pacman_installed() { pacman -Qq "$1" >/dev/null 2>&1; }
pacman_version() { pacman -Q "$1" | cut -d' ' -f2; }
pacman_remove() { $SUDO pacman -Rns --noconfirm "$1"; }
# Arch keeps no old versions: always the current one.
pacman_install() { $SUDO pacman -S --needed --noconfirm "$1"; }
# No partial upgrades on Arch: this is always a full system upgrade.
pacman_upgrade() { $SUDO pacman -Syu --noconfirm; }

# /// aur (paru) ///

aur_installed() { pacman_installed "$1"; }
aur_version() { pacman_version "$1"; }
aur_remove() { pacman_remove "$1"; }
aur_install() { paru -S --needed --noconfirm "$1"; }
# Upgrades every installed AUR package, not only the listed ones.
aur_upgrade() { paru -Sua --noconfirm; }

##
# @brief Build paru from the AUR (there is no helper yet to install it with).
##
paru_setup() {
    has_cmd paru && return 0
    local dir="${XDG_CACHE_HOME:-$HOME/.cache}/dot-paru"
    info "Building paru from the AUR"
    rm -rf "$dir"
    mkdir -p "${dir%/*}"
    git clone --depth=1 https://aur.archlinux.org/paru.git "$dir"
    (cd "$dir" && makepkg -si --noconfirm)
    rm -rf "$dir"
    hash -r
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

# Pins to the locked version when there is one; falls back to the manifest entry.
mise_install() {
    if [[ -n ${2:-} ]] && mise use -g "${1%%@*}@$2"; then return 0; fi
    mise use -g "$1"
}

# /// Sections ///

# The command behind a section.
section_tool() { [[ $1 == aur ]] && printf 'paru\n' || printf '%s\n' "$1"; }

##
# @brief Check that the tool behind a section is available, warning when it is not.
#
# @param section Section name.
##
section_usable() {
    has_cmd "$(section_tool "$1")" || { warn "$1 is not available on PATH; run './dot.sh init'; skipping"; return 1; }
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
# With pin, missing packages are installed at their locked version where the
# manager supports it, and every listed package is compared with the lock: a
# difference only warns.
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
            "${section}_install" "$pkg" "$want" || { warn "$section: failed to install $name"; continue; }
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
    has_cmd pacman || die "This script supports Arch Linux (pacman) only."
    install_section pacman "$1" # provides flatpak
    for s in "${SECTIONS[@]}"; do prune_section "$s"; done
    for s in aur flatpak mise; do install_section "$s" "$1"; done
}

##
# @brief Install the tools dot.sh itself needs (sudo, base-devel, git, curl, flatpak, mise, paru) when missing.
#
# These are bootstrap tools, so they are not listed in packages.conf or packages.lock.
##
init() {
    local missing=() tool bashrc line
    has_cmd pacman || die "This script supports Arch Linux (pacman) only."
    (( EUID != 0 )) || die "Run as a normal user: makepkg refuses to build paru as root."
    has_cmd sudo || die "sudo is missing; run as root: pacman -S sudo"

    bashrc=$(cd -- "$ROOT/../.." && pwd)/.bashrc
    line="[ -f \"$bashrc\" ] && source \"$bashrc\""
    touch ~/.bashrc
    grep -qxF -- "$line" ~/.bashrc || echo "$line" >> ~/.bashrc

    for tool in base-devel git curl flatpak mise; do pacman -Qq "$tool" >/dev/null 2>&1 || missing+=("$tool"); done
    if (( ${#missing[@]} )); then
        info "Installing ${missing[*]}"
        $SUDO pacman -S --needed --noconfirm "${missing[@]}"
    fi
    paru_setup
    flatpak_setup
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
# @brief Upgrade the system, install missing packages, prune removed ones, upgrade the rest, rewrite the lock.
##
update() {
    local s
    has_cmd pacman || die "This script supports Arch Linux (pacman) only."
    # No partial upgrades on Arch: upgrade before installing anything new.
    info "Upgrading the system"
    pacman_upgrade
    sync 0
    for s in aur flatpak mise; do upgrade_section "$s"; done
    lock_write
    ok "Done."
}

main() {
    require_file "$MANIFEST"

    cli_init "dot.sh" "0.1.0" "Arch dotfiles bootstrap (packages listed in packages.conf)."
    cli_add init    "Install the tools dot.sh needs: base-devel, git, curl, flatpak, mise, paru" init
    cli_add install "Install what packages.lock says (a mismatch only warns)" install
    cli_add update  "Upgrade, install missing, prune removed, then rewrite packages.lock" update
    cli_add lock    "Rewrite packages.lock from what is installed now" lock_write
    cli_run "$@"
}

main "$@"
