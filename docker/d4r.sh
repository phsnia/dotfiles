#!/usr/bin/env bash
#
# d4r.sh — Docker compose folder scaffolder.
#
#   ./d4r.sh template <name>
#   ./d4r.sh 1panel <name> [version]
#   ./d4r.sh up [service...]
#   ./d4r.sh down [service...]

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
KERNEL="$ROOT/../bash/hmw/Kernel"
source "$KERNEL/core.sh"
source "$KERNEL/cli.sh"
trap_errors

# Services started (and waited on until healthy) before everything else.
DB_SERVICES=(postgres mysql)

##
# @brief Create a folder with a compose.yml and .env.example template.
#
# @param name Folder name to create in the current directory.
##
template() {
    local name=${1:-}
    local dir="$PWD/$name"

    [[ -n $name ]] || die "usage: $CLI_NAME template <name>"
    exists "$dir" && die "Folder already exists: $dir"

    ensure_dir "$dir"

    cat > "$dir/compose.yml" <<'EOF'
services:
  app:
    image: ${APP_IMAGE}
    container_name: ${CONTAINER_NAME:-app}
    env_file:
      - .env
    ports:
      - "${APP_PORT:-8080}:8080"
    restart: unless-stopped
EOF

    cat > "$dir/.env.example" <<'EOF'
APP_IMAGE=
CONTAINER_NAME=
APP_PORT=
EOF

    ok "Created $dir"
}

##
# @brief Create a 1Panel local app package from templates/1panel.
#
# Template files live in templates/1panel and use __NAME__ as the app-name
# placeholder; the template's "version" folder is renamed to <version>.
#
# @param name App key/folder name (lowercase letters, digits, '-', '_').
# @param version App version folder (default: 1.0.0; no leading 'v').
##
template_1panel() {
    local name=${1:-} version=${2:-1.0.0}
    local dir="$PWD/$name" tmpl="$ROOT/templates/1panel" file
    local -a files=()

    [[ -n $name ]] || die "usage: $CLI_NAME 1panel <name> [version]"
    [[ $name =~ ^[a-z0-9][a-z0-9_-]*$ ]] ||
        die "invalid app name: $name (use lowercase letters, digits, '-' or '_')"
    [[ $version != v* ]] || die "version must not start with 'v': $version"
    [[ $version =~ ^[0-9][0-9A-Za-z._-]*$ ]] || die "invalid version: $version"
    exists "$dir" && die "Folder already exists: $dir"
    [[ -d $tmpl ]] || die "Template not found: $tmpl"

    ensure_dir "$dir"
    cp -a "$tmpl/." "$dir/"
    mv "$dir/version" "$dir/$version"

    mapfile -d '' files < <(find "$dir" -type f \
        ! -name '*.png' ! -name '*.jpg' ! -name '*.jpeg' ! -name '*.webp' -print0)
    (( ${#files[@]} )) || true
    for file in "${files[@]}"; do
        sed -i "s/__NAME__/$name/g" "$file"
    done

    ok "Created 1Panel app template: $dir ($version)"
}

##
# @brief Start the stack from compose.yml: databases first, then the rest.
#
# Services whose container already exists (any state or project) are skipped.
#
# @param service... Optional services to start (default: all).
##
stack_up() {
    local -a want=("$@") db=() rest=() rows=()
    local row svc cname

    mapfile -t rows < <(docker compose -f "$ROOT/compose.yml" config --format json |
        python3 -c '
import json, sys
for n, s in json.load(sys.stdin)["services"].items():
    print(n + "\t" + s.get("container_name", ""))')

    for row in "${rows[@]}"; do
        svc=${row%%$'\t'*}
        cname=${row#*$'\t'}
        if (( ${#want[@]} )) && [[ " ${want[*]} " != *" $svc "* ]]; then
            continue
        fi
        if [[ -n $cname ]] && docker inspect "$cname" >/dev/null 2>&1; then
            info "skip $svc (container '$cname' exists)"
            continue
        fi
        if [[ " ${DB_SERVICES[*]} " == *" $svc "* ]]; then
            db+=("$svc")
        else
            rest+=("$svc")
        fi
    done

    if (( ${#db[@]} )); then
        info "starting databases: ${db[*]}"
        docker compose -f "$ROOT/compose.yml" up -d --wait "${db[@]}"
    fi
    if (( ${#rest[@]} )); then
        info "starting: ${rest[*]}"
        docker compose -f "$ROOT/compose.yml" up -d --no-deps "${rest[@]}"
    fi
    ok "up done"
}

##
# @brief Stop and remove the stack's containers (volumes are kept).
#
# @param service... Optional services to stop (default: all).
##
stack_down() {
    if (( $# )); then
        docker compose -f "$ROOT/compose.yml" rm -sf "$@"
    else
        docker compose -f "$ROOT/compose.yml" down
    fi
    ok "down done"
}

main() {
    cli_init "d4r.sh" "0.1.0" "Docker compose helper"
    cli_add template "Create folder with compose.yml and .env.example" template
    cli_add 1panel "Create a 1Panel local app package from templates/1panel" template_1panel
    cli_add up "Start the stack (databases first, skip existing containers)" stack_up
    cli_add down "Stop and remove the stack's containers (keeps volumes)" stack_down
    cli_run "$@"
}

main "$@"