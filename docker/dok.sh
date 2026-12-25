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
# @brief Start the stack from compose.entry.yml: databases first, then the rest.
#
# Services whose container already exists (any state or project) are skipped.
#
# @param service... Optional services to start (default: all).
##
stack_up() {
    local -a want=("$@") db=() rest=() rows=()
    local row svc cname config

    require_cmd jq
    config=$(docker compose -f "$ROOT/compose.entry.yml" config --format json) ||
        die "docker compose config failed (missing .env or required variables?)"

    mapfile -t rows < <(jq -r '.services | to_entries[] |
        "\(.key)\t\(.value.container_name // "")"' <<< "$config")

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
        docker compose -f "$ROOT/compose.entry.yml" up -d --wait "${db[@]}"
    fi
    if (( ${#rest[@]} )); then
        info "starting: ${rest[*]}"
        docker compose -f "$ROOT/compose.entry.yml" up -d --no-deps "${rest[@]}"
    fi
    ok "up done"
}

##
# @brief Generate .env files from */.../.env.example.
#
# $ROOT/.env merges every example (skipping shared keys APP_IMAGE,
# CONTAINER_NAME, APP_PORT so each included service keeps its compose default).
# Missing per-service .env files are created from their own .env.example.
# Passwords are set to 123456; apps with stricter rules get a variant
# (PocketBase needs >=8 chars, 1Panel also rejects plain digit sequences,
# Conduktor needs upper, lower, digit and symbol);
# encryption keys get a random 32-char value.
##
# Print the value to use for key $1, given the example value $2.
_env_value() {
    local key=$1 random

    case $key in
        *ENCRYPTION_KEY*|*_SECRET)
            random=$(head -c 512 /dev/urandom | LC_ALL=C tr -dc 'A-Za-z0-9')
            printf '%s' "${random:0:32}" ;;
        PANEL_PASSWORD)           printf '12345678a' ;;      # not a plain digit sequence
        CONDUKTOR_ADMIN_PASSWORD) printf 'Conduktor@123' ;;  # upper, lower, digit, symbol
        PB_ADMIN_PASSWORD)        printf '12345678' ;;       # at least 8 chars
        *PASS*)                   printf '123456' ;;
        *)                        printf '%s' "$2" ;;
    esac
}

env_pwd() {
    local dest="$ROOT/.env" tmp example env line key value
    local assignment='^([A-Za-z_][A-Za-z0-9_]*)=(.*)$'
    local -a examples=() lines=() keys=()
    local -A merged=()

    shopt -s globstar nullglob
    local LC_ALL=C   # stable file order
    examples=("$ROOT"/**/.env.example)

    for example in "${examples[@]}"; do
        mapfile -t lines < "$example"
        lines=("${lines[@]%$'\r'}")
        env=${example%.example}

        if ! exists "$env"; then
            (
                umask 077
                for line in "${lines[@]}"; do
                    if [[ $line =~ $assignment ]]; then
                        key=${BASH_REMATCH[1]}
                        line="$key=$(_env_value "$key" "${BASH_REMATCH[2]}")"
                    fi
                    printf '%s\n' "$line"
                done > "$env"
            )
            info "Generated $env"
        fi

        for line in "${lines[@]}"; do
            [[ $line =~ $assignment ]] || continue
            key=${BASH_REMATCH[1]} value=${BASH_REMATCH[2]}
            case $key in APP_IMAGE|CONTAINER_NAME|APP_PORT) continue ;; esac
            [[ -v merged[$key] ]] || keys+=("$key")
            [[ -n ${merged[$key]:-} ]] || merged[$key]=$(_env_value "$key" "$value")
        done
    done

    tmp=$(mktemp "$dest.XXXXXX")
    {
        printf '# Generated by d4r.sh pwd — do not commit.\n'
        for key in "${keys[@]}"; do
            printf '%s=%s\n' "$key" "${merged[$key]}"
        done
    } > "$tmp"
    mv -f "$tmp" "$dest"
    chmod 600 "$dest"
    ok "Generated $dest"
}

##
# @brief Stop and remove the stack's containers (volumes are kept).
#
# @param service... Optional services to stop (default: all).
##
stack_down() {
    if (( $# )); then
        docker compose -f "$ROOT/compose.entry.yml" rm -sf "$@"
    else
        docker compose -f "$ROOT/compose.entry.yml" down
    fi
    ok "down done"
}

main() {
    cli_init "d4r.sh" "0.1.0" "Docker compose helper"
    cli_add template "Create folder with compose.yml and .env.example" template
    cli_add pwd "Generate .env from .env.example (passwords=123456, random key)" env_pwd
    cli_add up "Start the stack (databases first, skip existing containers)" stack_up
    cli_add down "Stop and remove the stack's containers (keeps volumes)" stack_down
    cli_run "$@"
}

main "$@"