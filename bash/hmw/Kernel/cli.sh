#!/usr/bin/env bash
# /// CLI ///
#
# Minimal subcommand framework built on core.sh.
#
# Source this file, register commands with cli_add, then call cli_run "$@".
# core.sh is sourced automatically.

source "$(dirname -- "${BASH_SOURCE[0]}")/core.sh"

declare -A CLI_COMMANDS=()
declare -A CLI_DESCRIPTIONS=()
CLI_NAME=${0##*/}
CLI_VERSION="0.1.0"
CLI_DESCRIPTION=""

##
# @brief Initialise the program name, version and description.
#
# Resets any previously registered commands.
#
# @param name Program name shown in usage.
# @param version Version printed by `--version`.
# @param description Text shown above the command list.
##
cli_init() {
    CLI_NAME=${1:-${0##*/}}
    CLI_VERSION=${2:-0.1.0}
    CLI_DESCRIPTION=${3:-}

    CLI_COMMANDS=()
    CLI_DESCRIPTIONS=()
}

##
# @brief Register a subcommand.
#
# @param name Command name typed by the user.
# @param description Text shown in the command list.
# @param function Shell function to call for the command.
##
cli_add() {
    CLI_COMMANDS[$1]=$3
    CLI_DESCRIPTIONS[$1]=$2
}

##
# @brief Print the usage message and command list.
##
cli_usage() {
    printf 'Usage: %s <command> [args...]\n' "$CLI_NAME"

    if [[ -n $CLI_DESCRIPTION ]]; then
        printf '\n%s\n' "$CLI_DESCRIPTION"
    fi

    if ((${#CLI_COMMANDS[@]})); then
        local name
        printf '\nCommands:\n'
        while IFS= read -r name; do
            printf '  %-14s %s\n' "$name" "${CLI_DESCRIPTIONS[$name]}"
        done < <(printf '%s\n' "${!CLI_COMMANDS[@]}" | sort)
    fi

    printf '\n  %-14s %s\n' help "Show this message"
    printf '  %-14s %s\n' version "Show the version"
}

##
# @brief Dispatch the first argument to a registered command.
#
# Handles `help`, `--help`, `-h`, `version`, `--version` and `-v` itself.
# Remaining arguments are passed through unchanged.
#
# @param ... Command name followed by its arguments.
# @return 1 when no command is given or the command is unknown.
##
cli_run() {
    local command=${1:-}

    case $command in
        "" )
            cli_usage
            return 1
            ;;
        help|-h|--help)
            cli_usage
            return 0
            ;;
        version|-v|--version)
            printf '%s %s\n' "$CLI_NAME" "$CLI_VERSION"
            return 0
            ;;
    esac

    local handler=${CLI_COMMANDS[$command]:-}
    if [[ -z $handler ]]; then
        err "Unknown command: $command"
        cli_usage >&2
        return 1
    fi

    shift
    "$handler" "$@"
}

