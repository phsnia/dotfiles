#!/usr/bin/env bash

##
# @brief Minimal stow for this repo's dots package.
#
# The package is `dots/`: every top-level entry is linked into `~/.config/`.
# Existing real paths are backed up under `~/.dotfiles-backups` instead of
# being overwritten, so re-running is safe.
#
# Used as a library by `linux/arch/bootstrap.sh` and runnable on its own.
##

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "$REPO_ROOT/bash/hmw/Kernel/core.sh"
STOW_PACKAGE_DIR="${STOW_PACKAGE_DIR:-$REPO_ROOT/dots}"
STOW_TARGET_DIR="${STOW_TARGET_DIR:-$HOME/.config}"
STOW_BACKUP_DIR="${STOW_BACKUP_DIR:-$HOME/.dotfiles-backups}"

##
# @brief Map a destination path to where its backup is stored.
#
# Paths under `$HOME` keep their relative layout; anything outside `$HOME`
# falls back to the leaf name.
#
# @param dest Destination path being backed up.
# @return Backup path under `STOW_BACKUP_DIR`.
##
backup_path() {
    local dest="$1" rel
    if [[ "$dest" == "$HOME"/* ]]; then
        rel="${dest#"$HOME"/}"
    else
        rel="${dest##*/}"   # outside $HOME: fall back to the leaf name
    fi
    printf '%s\n' "$STOW_BACKUP_DIR/$rel.bak"
}

##
# @brief Symlink `src` to `dest`.
#
# An existing real path is removed only when it already matches the source;
# otherwise it is backed up first.
#
# @param src Source path to link from.
# @param dest Destination link path.
##
link_config() {
    local src="$1" dest="$2"

    if is_link "$dest"; then
        rm -f "$dest"
    elif is_dir "$src" && is_dir "$dest"; then
        diff -rq "$src" "$dest" &>/dev/null && rm -rf "$dest"
    elif exists "$dest" && cmp -s "$src" "$dest"; then
        rm -f "$dest"
    fi

    if exists "$dest" || is_link "$dest"; then
        local backup
        backup="$(backup_path "$dest")"
        if declare -F step >/dev/null 2>&1; then
            step 1 "Backing up existing $dest -> $backup"
        fi
        ensure_dir "$(dirname "$backup")"
        rm -rf "$backup"
        mv "$dest" "$backup"
    fi

    ln -sTfn "$src" "$dest"
}

##
# @brief Link every entry in the dots package into the target directory.
#
# @return 1 when the package directory is missing.
##
stow_dots() {
    is_dir "$STOW_PACKAGE_DIR" || { err "stow: missing package: $STOW_PACKAGE_DIR"; return 1; }

    ensure_dir "$STOW_TARGET_DIR"

    local entry dest
    for entry in "$STOW_PACKAGE_DIR"/*; do
        dest="$STOW_TARGET_DIR/${entry##*/}"
        link_config "$entry" "$dest"
    done

    # Bar config lives under quickshell/ but is also addressed as ~/.config/kurukurubar.
    link_config "$STOW_PACKAGE_DIR/quickshell/kurukurubar" "$STOW_TARGET_DIR/kurukurubar"
}

# if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
#     source "$(dirname -- "${BASH_SOURCE[0]}")/cli.sh"
#     cli_init "$(basename "$0")" "0.1.0" "Minimal stow for this repo's dots package."
#     cli_add link "Link dots into $STOW_TARGET_DIR" stow_dots
#     cli_run "${1:-link}"
# fi
