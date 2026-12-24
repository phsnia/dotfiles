#!/usr/bin/env bash
#
# bootstrap.sh — Debian/Ubuntu dotfiles installer & configurator
#
# Usage:
#   ./bootstrap.sh                    # run every stage
#   ./bootstrap.sh system docker      # run only the named stages
#
# Stages: packages, system, docker, ssh, github, i3, alacritty, data
# Packages come from dot.sh (packages.conf / packages.lock).
#
set -Eeuo pipefail

# Directories

readonly DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly REPO_DIR="$(cd -- "$DOTFILES_DIR/../.." && pwd)"
readonly CONFIG_DIR="$HOME/.config"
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

# --- Dotfiles: ssh, github, i3 ---

# stow helpers: backup_path, link_config.
source "$REPO_DIR/bash/hmw/Kernel/stow.sh"

# Install openssh-client, link dots/ssh into ~/.config/ssh, and point
# ~/.ssh/config at it.
#
# ~/.ssh cannot be linked wholesale (private keys live there), and ssh has no
# XDG support, so ~/.ssh/config gets a one-line Include shim.
#
# @example
#   ssh_setup
ssh_setup() {
    info "Configuring ssh..."

    if ! has_cmd ssh; then
        step 1 "Installing openssh-client"
        sudo apt-get update
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -y openssh-client
    fi
    has_cmd ssh || die "ssh is not installed; could not install openssh-client."

    local include="Include ~/.config/ssh/config"

    ensure_dir "$CONFIG_DIR"
    link_config "$REPO_DIR/dots/ssh" "$CONFIG_DIR/ssh"

    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"
    if [[ ! -e "$HOME/.ssh/config" ]]; then
        step 1 "Creating ~/.ssh/config shim"
        printf '%s\n' "$include" >"$HOME/.ssh/config"
        chmod 600 "$HOME/.ssh/config"
    elif ! grep -qF '~/.config/ssh/config' "$HOME/.ssh/config"; then
        warn "~/.ssh/config exists without the dotfiles include; add:"
        warn "  $include"
    fi

    # Seed the gitignored ssh/local so the include always resolves.
    if [[ ! -f "$CONFIG_DIR/ssh/local" ]]; then
        step 1 "Seeding ~/.config/ssh/local from local.example"
        install -m 600 "$CONFIG_DIR/ssh/local.example" "$CONFIG_DIR/ssh/local"
    else
        chmod 600 "$CONFIG_DIR/ssh/local"
    fi
    ok "ssh configured."
}

# Link dots/git, write the git identity, and make an ed25519 key for GitHub.
#
# The identity comes from GIT_NAME / GIT_EMAIL, or is asked for on a terminal.
# The key gets a passphrase prompt on a terminal and none otherwise.
# Nothing is sent to GitHub: add the printed public key there yourself.
#
# @example
#   GIT_NAME="Ada" GIT_EMAIL="ada@example.com" ./bootstrap.sh github
github_setup() {
    info "Configuring git and GitHub..."
    local name="${GIT_NAME:-}" email="${GIT_EMAIL:-}" key="$HOME/.ssh/id_ed25519"

    has_cmd git || die "git is not installed; run './bootstrap.sh packages' first."
    ensure_dir "$CONFIG_DIR"
    link_config "$REPO_DIR/dots/git" "$CONFIG_DIR/git"

    local local_cfg="$CONFIG_DIR/git/local"
    if [[ ! -f "$local_cfg" ]]; then
        if [[ -t 0 ]]; then
            [[ -n $name ]] || read -r -p "Git user.name: " name
            [[ -n $email ]] || read -r -p "Git user.email: " email
        fi
        if [[ -n $name && -n $email ]]; then
            step 1 "Writing git identity to ~/.config/git/local"
            printf '[user]\n\tname = %s\n\temail = %s\n' "$name" "$email" >"$local_cfg"
        else
            warn "No git identity; set GIT_NAME and GIT_EMAIL, or edit ~/.config/git/local"
            install -m 600 "$CONFIG_DIR/git/local.example" "$local_cfg"
        fi
        chmod 600 "$local_cfg"
    fi

    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"
    if [[ ! -f "$key" ]]; then
        step 1 "Generating $key"
        email=$(git config user.email || true)
        if [[ -t 0 ]]; then
            ssh-keygen -t ed25519 -C "${email:-$USER@$(hostname)}" -f "$key"
        else
            ssh-keygen -t ed25519 -C "${email:-$USER@$(hostname)}" -f "$key" -N ""
        fi
    fi

    ok "Add this public key at https://github.com/settings/ssh/new :"
    cat "$key.pub"
    info "Then verify the host fingerprint and run: ssh -T git@github.com"
}

# Link dots/i3 into ~/.config/i3; start i3 from ~/.xinitrc when there is none.
#
# Needs the i3 package from packages.conf (run the packages stage first).
#
# @example
#   i3_setup
i3_setup() {
    info "Configuring i3..."
    has_cmd i3 || die "i3 is not installed; run './bootstrap.sh packages' first."

    ensure_dir "$CONFIG_DIR"
    link_config "$REPO_DIR/dots/i3" "$CONFIG_DIR/i3"

    if [[ ! -e "$HOME/.xinitrc" ]]; then
        step 1 "Writing ~/.xinitrc (startx runs i3)"
        # startx from a TTY leaves XDG_SESSION_TYPE=tty (RustDesk requires x11)
        # and leaves DISPLAY/XAUTHORITY out of systemd --user, which makes
        # xdg-desktop-portal-gtk fail and Flatpak apps stall ~25s per call.
        cat >"$HOME/.xinitrc" <<'XINITRC'
export XDG_SESSION_TYPE=x11
dbus-update-activation-environment --systemd DISPLAY XAUTHORITY XDG_SESSION_TYPE
exec i3
XINITRC
    fi

    # Desktop override: force XDG_SESSION_TYPE=x11 for the Flatpak RustDesk too
    # (covers an already-running i3 session that still has XDG_SESSION_TYPE=tty).
    ensure_dir "$HOME/.local/share/applications"
    link_config "$REPO_DIR/dots/applications/com.rustdesk.RustDesk.desktop" \
        "$HOME/.local/share/applications/com.rustdesk.RustDesk.desktop"
    ok "i3 configured. Start it with: startx"
}

# Write ~/.config/alacritty/alacritty.toml with the default font.
#
# The shared dots/alacritty config sets Comic Mono and imports generated
# colours, neither of which exists on Debian, so this writes its own: no
# [font] table, which leaves Alacritty on its default font and size.
#
# @example
#   alacritty_setup
alacritty_setup() {
    info "Configuring alacritty..."
    has_cmd alacritty || die "alacritty is not installed; run './bootstrap.sh packages' first."

    local dir="$CONFIG_DIR/alacritty" dest="$CONFIG_DIR/alacritty/alacritty.toml"
    local marker="# Generated by linux/debian/bootstrap.sh; default font."

    ensure_dir "$dir"
    if is_link "$dest"; then
        rm -f "$dest"
    elif [[ -f $dest ]] && ! grep -qF "$marker" "$dest"; then
        local backup
        backup="$(backup_path "$dest")"
        step 1 "Backing up existing $dest -> $backup"
        ensure_dir "$(dirname "$backup")"
        rm -rf "$backup"
        mv "$dest" "$backup"
    fi

    cat >"$dest" <<TOML
$marker
[window]
opacity = 0.85

[[keyboard.bindings]]
key = "Return"
mods = "Shift"
chars = "\\u001B\\r"
TOML
    ok "alacritty configured (default font)."
}

# --- Data: 30 GB /d for Docker ---

# Create a 30 GB ext4 image on /, mount it at /d and move Docker's data there.
#
# Containers stop during the copy. The old /var/lib/docker is kept.
# Failures are checked explicitly: main's `||` disables errexit in stages.
#
# @example
#   data_setup
data_setup() {
    info "Configuring /d (30 GB) for Docker..."
    local img="/var/lib/docker-data.img" mp="/d" root="/d/docker"
    local json="/etc/docker/daemon.json" dropin="/etc/systemd/system/docker.service.d"

    if [[ -e $json ]] && ! grep -qF "\"$root\"" "$json"; then
        die "$json already exists; set \"data-root\": \"$root\" there yourself."
    fi

    if ! sudo test -e "$img"; then
        step 1 "Creating $img"
        sudo fallocate -l 30G "$img.tmp" &&
            sudo chmod 600 "$img.tmp" &&
            sudo mkfs.ext4 -q -F -m 0 -E nodiscard -L docker-data "$img.tmp" &&
            sudo mv "$img.tmp" "$img" || die "Failed to create $img"
    fi

    sudo mkdir -p "$mp" || die "Failed to create $mp"
    if ! grep -qF "$img $mp " /etc/fstab; then
        step 1 "Appending fstab entry"
        printf '\n# Docker data (30 GB image)\n%s\n' "$img $mp ext4 loop,nofail,X-fstrim.notrim 0 0" |
            sudo tee -a /etc/fstab >/dev/null || die "Failed to update /etc/fstab"
    fi
    sudo systemctl daemon-reload
    findmnt -M "$mp" >/dev/null || sudo mount "$mp" || die "Failed to mount $mp"

    if [[ -e $json ]]; then
        ok "Docker is already configured to use $root."
        return
    fi

    step 1 "Stopping Docker and copying /var/lib/docker to $root"
    sudo systemctl stop docker.socket docker.service || die "Failed to stop Docker"
    if ! { sudo rm -rf "$root" && sudo cp -ax /var/lib/docker "$root"; }; then
        sudo systemctl start docker
        die "Copy failed; Docker still uses /var/lib/docker."
    fi

    # Without /d mounted, Docker must not start on an empty directory.
    step 1 "Pointing Docker at $root"
    sudo mkdir -p /etc/docker "$dropin" &&
        printf '[Unit]\nRequiresMountsFor=%s\n' "$mp" |
        sudo tee "$dropin/data-root.conf" >/dev/null &&
        printf '{\n  "data-root": "%s"\n}\n' "$root" | sudo tee "$json" >/dev/null ||
        die "Failed to write Docker config"
    sudo systemctl daemon-reload
    sudo systemctl start docker || die "Docker failed to start; see: journalctl -u docker"
    [[ $(sudo docker info --format '{{.DockerRootDir}}') == "$root" ]] ||
        die "Docker is not using $root"
    ok "Docker data is in $root. Old copy kept in /var/lib/docker."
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
    ((${#stages[@]})) || stages=(packages system docker ssh github i3 alacritty data)

    cli_init "bootstrap.sh" "0.1.0" "Debian dotfiles installer; run stages: packages system docker ssh github i3 alacritty data."
    cli_add packages  "Upgrade the system, install packages with dot.sh" packages
    cli_add system    "Set timezone and NTP"                             system
    cli_add docker    "Enable docker, add user to its group"             docker_setup
    cli_add ssh       "Install openssh-client and link ssh config"       ssh_setup
    cli_add github    "Link git config, write identity, make an ssh key" github_setup
    cli_add i3        "Link the i3 config, write ~/.xinitrc"             i3_setup
    cli_add alacritty "Write the alacritty config (default font)"       alacritty_setup
    cli_add data      "Create 30 GB /d and move Docker data there"       data_setup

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
