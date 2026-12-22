#!/usr/bin/env bash
#
# bootstrap.sh — Debian/Ubuntu dotfiles installer & configurator
#
# Usage:
#   ./bootstrap.sh                    # run every stage
#   ./bootstrap.sh system docker      # run only the named stages
#
# Stages: packages, system, docker
# Packages come from dot.sh (packages.conf / packages.lock).
#
set -Eeuo pipefail

# Directories

readonly DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly REPO_DIR="$(cd -- "$DOTFILES_DIR/../.." && pwd)"
readonly DOT="$DOTFILES_DIR/dot.sh"

# Source framework (brings in core.sh: ok, err, warn, info, die, is_file, etc.)
source "$REPO_DIR/bash/hmw/Kernel/cli.sh"

# Sub-step logger; level arg is consumed, one tab indent per call.
step() {
    [[ $# -gt 1 && $1 == [0-9]* ]] && shift
    printf "\t${BLUE}->${RESET} %s\n" "$*"
}

# --- Packages ---

# Upgrade the system, then install packages.conf through dot.sh.
#
# @example
#   packages
packages() {
    info "Updating system..."
    sudo apt-get update
    sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -y

    info "Installing packages with dot.sh..."
    "$DOT" init
    "$DOT" install
    ok "Packages installed."
}

# --- System: timezone & NTP ---

# Configure system timezone and NTP.
#
# Minimal Debian images ship without systemd-timesyncd, so NTP is only
# switched on when a time-sync service exists.
#
# @example
#   system
system() {
    info "Configuring system time..."
    sudo timedatectl set-timezone Asia/Ho_Chi_Minh
    sudo timedatectl set-ntp true ||
        warn "NTP not enabled; install systemd-timesyncd or chrony"
    ok "System time configured."
}

# --- Docker ---

# Enable docker and add the user to the docker group.
#
# Needs the docker.io package from packages.conf (run the packages stage first).
#
# @example
#   docker_setup
docker_setup() {
    info "Configuring Docker..."
    has_cmd docker || die "docker is not installed; run './bootstrap.sh packages' first."
    step 1 "Enabling Docker service"
    sudo systemctl enable --now docker
    step 1 "Adding user to docker group (log out and in to apply)"
    sudo usermod -aG docker "$USER"
    ok "Docker configured."
}

# /// Main ///
# Entry point: run the requested stages (or all of them).
#
# @param {...string} stage - Stage names to run. Defaults to all stages.
# @example
#   main packages system
main() {
    ((EUID != 0)) || die "Do not run as root. Run as a normal user (uses sudo internally)."
    has_cmd apt-get || die "This script supports apt-based systems (Debian/Ubuntu) only."
    is_file "$DOT" || die "Missing $DOT"

    local stages=("$@")
    ((${#stages[@]})) || stages=(packages system docker)

    cli_init "bootstrap.sh" "0.1.0" "Debian dotfiles installer; run stages: packages system docker."
    cli_add packages "Upgrade the system, install packages with dot.sh" packages
    cli_add system   "Set timezone and NTP"                             system
    cli_add docker   "Enable docker, add user to its group"             docker_setup

    local stage
    for stage in "${stages[@]}"; do
        info ">>> Stage: $stage"
        cli_run "$stage" || exit 1
    done

    ok "All done."
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
