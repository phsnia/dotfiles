#!/usr/bin/env bash
# /// Core ///
#
# Core utilities for bash

# /// ANSI Colors ///
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'

# /// Text Styles ///
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

# /// Logging ///

##
# @brief Print a green success line.
#
# @param msg Message to print.
##
ok() {
    printf "${GREEN}==>${RESET} %s\n" "$*"
}

##
# @brief Print a red error line to stderr.
#
# @param msg Message to print.
##
err() {
    printf "${RED}==>${RESET} %s\n" "$*" >&2
}

##
# @brief Print a yellow warning line to stderr.
#
# @param msg Message to print.
##
warn() {
    printf "${YELLOW}==>${RESET} %s\n" "$*" >&2
}

##
# @brief Print a blue informational line.
#
# @param msg Message to print.
##
info() {
    printf "${BLUE}==>${RESET} %s\n" "$*"
}

# /// Error handling ///

##
# @brief Print an error line and exit with status 1.
#
# @param msg Message to print.
##
die() {
    err "$*"
    exit 1
}

##
# @brief Install an ERR trap that reports the failing line and exit code.
#
# Callers should enable errexit inheritance (`set -E`) so the trap also fires
# inside functions and subshells.
##
trap_errors() {
    trap 'err "Command failed at line $LINENO (exit code: $?)"' ERR
}

##
# @brief Check whether a command is available on PATH.
#
# @param cmd Command name to look up.
# @return 0 if found, 1 otherwise.
##
has_cmd() {
    command -v "$1" >/dev/null 2>&1
}

##
# @brief Exit unless every command in the argument list is available on PATH.
#
# @param ... Command names to check.
##
require_cmd() {
    local cmd

    for cmd in "$@"; do
        has_cmd "$cmd" || die "Require command not found: $cmd"
    done
}

# /// Platform ///

##
# @brief Print the current platform: linux, macos, windows, bsd or unknown.
#
# Decided from $OSTYPE at call time. `windows` covers Git Bash, MSYS2 and
# Cygwin; WSL reports `linux` (see is_wsl).
##
platform() {
    case "${OSTYPE:-}" in
        linux*)                     printf 'linux\n' ;;
        darwin*)                    printf 'macos\n' ;;
        msys*|cygwin*|win32*)       printf 'windows\n' ;;
        freebsd*|openbsd*|netbsd*)  printf 'bsd\n' ;;
        *)                          printf 'unknown\n' ;;
    esac
}

##
# @brief Check whether the platform is Linux (WSL included).
#
# @return 0 on Linux, 1 otherwise.
##
is_linux() {
    [[ $(platform) == linux ]]
}

##
# @brief Check whether the platform is macOS.
#
# @return 0 on macOS, 1 otherwise.
##
is_macos() {
    [[ $(platform) == macos ]]
}

##
# @brief Check whether the platform is Windows (Git Bash, MSYS2 or Cygwin).
#
# @return 0 on Windows, 1 otherwise.
##
is_windows() {
    [[ $(platform) == windows ]]
}

##
# @brief Check whether bash runs inside Windows Subsystem for Linux.
#
# @return 0 under WSL, 1 otherwise.
##
is_wsl() {
    is_linux && [[ -r /proc/version && $(< /proc/version) == *[Mm]icrosoft* ]]
}

##
# @brief Exit unless the current platform is one of the given names.
#
# @param ... Allowed platform names, as printed by `platform`.
##
require_platform() {
    local allowed current
    current=$(platform)

    for allowed in "$@"; do
        [[ $current == "$allowed" ]] && return 0
    done
    die "Unsupported platform: $current (need: $*)"
}

# /// Filesystem ///

##
# @brief Check whether a path is a regular file.
#
# @param path Path to check.
# @return 0 if it is a file, 1 otherwise.
##
is_file() {
    [[ -f "$1" ]]
}

##
# @brief Check whether a path is a directory.
#
# @param $1 The path string to check.
# @return 0 if it is a directory, 1 otherwise.
##
is_dir() {
    [[ -d "$1" && -d "$1" ]]
}

##
# @brief Check whether a path is a symbolic link.
#
# @param path Path to check.
# @return 0 if it is a symlink, 1 otherwise.
##
is_link() {
    [[ -L "$1" ]]
}

##
# @brief Check whether a path exists in any form.
#
# @param path Path to check.
# @return 0 if it exists, 1 otherwise.
##
exists() {
    [[ -e "$1" ]]
}

##
# @brief Check whether a path is empty.
#
# A directory is empty when it holds no entries. A file is empty when its size
# is zero.
#
# @param path Path to check.
# @return 0 if empty, 1 otherwise.
##
is_empty() {
    local path=$1

    exists "$path" || return 1
    if is_dir "$path"; then
        [[ -z $(find "$path" -mindepth 1 -maxdepth 1 -print -quit) ]]
    else
        [[ ! -s "$path" ]]
    fi
}

##
# @brief Create a directory and its missing parents.
#
# @param path Directory path to create.
##
ensure_dir() {
    mkdir -p "$1"
}

##
# @brief Exit unless every argument is a regular file.
#
# @param ... File paths to check.
##
require_file() {
    local path

    for path in "$@"; do
        is_file "$path" || die "File not found: $path"
    done
}

##
# @brief Exit unless every argument is a directory.
#
# @param ... Directory paths to check.
##
require_dir() {
    local path

    for path in "$@"; do
        is_dir "$path" || die "Directory not found: $path"
    done
}
