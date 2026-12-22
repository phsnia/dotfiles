#!/usr/bin/env bash
#
# supa.sh — self-hosted Supabase stack on Docker.
#
# Wraps the official compose stack from supabase/supabase: the `docker/` folder
# at tag `self-hosted/v0.8.7`. The stack is fetched with a sparse clone into
# $SUPABASE_DIR (~/.supabase) so secrets and volumes stay out of the repo, and
# everything is driven through upstream's own run.sh.
#
# The .env in this folder belongs to the app container (compose.yml).
# The stack's .env — POSTGRES_PASSWORD, JWT_SECRET, JWT_KEYS, SUPABASE_SECRET_KEY
# — is $SUPABASE_DIR/.env and is never committed.

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
KERNEL="$ROOT/../../bash/hmw/Kernel"
source "$KERNEL/core.sh"
source "$KERNEL/cli.sh"
trap_errors

DIR="${SUPABASE_DIR:-$HOME/.supabase}"
DOTENV="$ROOT/.env"
REPO="${SUPABASE_REPO:-https://github.com/supabase/supabase}"
TAG="${SUPABASE_TAG:-self-hosted/v0.8.7}"
PROJECT="${SUPABASE_PROJECT:-supabase}"
MARKER="$DIR/.supabase-version"

TMP=""

##
# @brief Remove the temporary clone directory, if any.
#
# Runs on EXIT. Returns 0 so it cannot trip the ERR trap.
##
cleanup() {
    if [[ -n $TMP ]]; then
        rm -rf "$TMP"
    fi
    return 0
}
trap cleanup EXIT

##
# @brief Print the docker network shared by the stack and app containers.
#
# Derived from the compose project name, so it is stable regardless of $DIR.
##
network() {
    printf '%s_default\n' "$PROJECT"
}

##
# @brief Check whether the stack files have been fetched into $DIR.
#
# @return 0 if present, 1 otherwise.
##
stack_installed() {
    is_file "$DIR/docker-compose.yml"
}

##
# @brief Exit unless the stack has been fetched into $DIR.
##
require_stack() {
    stack_installed || die "Stack not installed in $DIR — run: $CLI_NAME up"
}

##
# @brief Exit unless the docker CLI can actually talk to the daemon.
#
# `docker compose version` only checks the client plugin; only `docker info`
# touches the socket, which is what fails with "permission denied" when the
# user is not in the docker group.
##
require_docker() {
    [[ $EUID -eq 0 ]] && die "Do not run as root: the stack would live in /root/.supabase and be root-owned.
Use your own user and grant docker access once:
  sudo usermod -aG docker ${SUDO_USER:-$USER} && newgrp docker"

    require_cmd docker
    docker compose version >/dev/null 2>&1 || die "docker compose plugin not found"
    docker info >/dev/null 2>&1 || die "Cannot reach the Docker daemon.
Add your user to the docker group, then log in again:
  sudo usermod -aG docker $USER && newgrp docker"
}

##
# @brief Run an upstream run.sh subcommand inside $DIR.
#
# The ERR trap is cleared inside the subshell so a failure is reported once
# (by the caller) instead of once per stack level.
#
# @param ... Arguments passed to run.sh (pull, start, stop, ...).
##
run_stack() {
    # COMPOSE_PROJECT_NAME lives here, not in the shared .env: the app compose
    # in this folder reads the same .env and would otherwise join the stack's
    # project (the stack's --remove-orphans would then delete the app).
    ( trap - ERR; cd "$DIR" && COMPOSE_PROJECT_NAME="$PROJECT" sh run.sh "$@" )
}

##
# @brief Pull stack images, retrying on registry/network hiccups.
#
# A single TLS handshake timeout (common behind VPNs or flaky DNS) aborts the
# whole parallel `docker compose pull`. Retry a few times with a short pause
# before giving up.
#
# @param ... Optional service names; empty pulls every service.
##
pull_images() {
    local attempt
    for attempt in 1 2 3; do
        if run_stack pull "$@"; then
            return 0
        fi
        if ((attempt < 3)); then
            warn "Image pull failed (attempt $attempt/3); retrying in $((attempt * 5))s"
            sleep $((attempt * 5))
        fi
    done
    die "Image pull failed after 3 attempts — check DNS/proxy access to registry-1.docker.io"
}

##
# @brief Sparse-clone docker/ from supabase/supabase at $TAG into $DIR.
#
# Upstream files are copied over the existing tree (utils, volumes, compose
# files) while .env is left untouched. $MARKER records the ref so repeated
# runs are a no-op and upgrades happen only when $TAG changes.
##
fetch_stack() {
    local ref=""
    [[ -f $MARKER ]] && ref="$(<"$MARKER")"
    [[ $ref == "ref=$TAG" ]] && return 0

    require_cmd git

    info "Fetching $REPO @ $TAG"
    TMP=$(mktemp -d)
    git clone --quiet --filter=blob:none --no-checkout --depth=1 \
        --branch "$TAG" "$REPO" "$TMP/repo"
    git -C "$TMP/repo" sparse-checkout init --cone
    git -C "$TMP/repo" sparse-checkout set docker
    git -C "$TMP/repo" checkout --quiet

    ensure_dir "$DIR"
    cp -a "$TMP/repo/docker/." "$DIR/"
    rm -rf "$TMP"
    TMP=""

    printf 'ref=%s\n' "$TAG" > "$MARKER"
}

##
# @brief Set KEY=value in $DOTENV, replacing any existing KEY= line.
#
# @param key Variable name.
# @param value Value to write.
##
env_set() {
    local key=$1 value=$2 tmp
    tmp=$(mktemp "$DOTENV.XXXXXX")
    awk -F= -v k="$key" -v v="$value" '
        BEGIN { OFS = "=" }
        $1 == k { print k, v; found = 1; next }
        { print $0 }
        END { if (!found) print k, v }
    ' "$DOTENV" > "$tmp"
    mv -f "$tmp" "$DOTENV"
}

##
# @brief Copy non-empty app keys from another env file into $DOTENV.
#
# @param file Env file to read APP_IMAGE/CONTAINER_NAME/APP_PORT from.
##
import_app_env() {
    local file=$1 line key val
    [[ -f $file ]] || return 0
    while IFS= read -r line; do
        key=${line%%=*}
        val=${line#*=}
        case $key in
            APP_IMAGE | CONTAINER_NAME | APP_PORT)
                if [[ -n $val ]]; then env_set "$key" "$val"; fi
                ;;
        esac
    done < "$file"
}

##
# @brief Remove a KEY= line from $DOTENV if present.
#
# @param key Variable name.
##
env_unset() {
    local key=$1 tmp
    grep -q "^$key=" "$DOTENV" 2>/dev/null || return 0
    tmp=$(mktemp "$DOTENV.XXXXXX")
    awk -F= -v k="$key" '$1 != k { print $0 }' "$DOTENV" > "$tmp"
    mv -f "$tmp" "$DOTENV"
}

##
# @brief Make sure the app-only keys are present in $DOTENV.
##
append_app_env() {
    local var
    for var in APP_IMAGE CONTAINER_NAME APP_PORT; do
        grep -q "^$var=" "$DOTENV" || printf '%s=\n' "$var" >> "$DOTENV"
    done
}

##
# @brief Point $DIR/.env at the repo's .env and generate secrets on first run.
#
# The stack's env lives in this folder's .env (gitignored) and $DIR/.env is a
# symlink to it, so stack password/keys and the app's APP_IMAGE/APP_PORT are
# edited in one file. Existing $DIR/.env is migrated in place.
#
# generate-keys.sh rewrites secrets unconditionally, so it must only run when
# no stack config exists yet — rerunning it would rotate JWT_SECRET and the
# Postgres password and invalidate every issued token.
##
ensure_env() {
    ensure_dir "$DIR"

    local fresh=0 tmp=""

    # Migrate a real stack .env from $DIR into the repo's .env.
    if is_file "$DIR/.env" && ! is_link "$DIR/.env"; then
        if is_file "$DOTENV"; then
            tmp=$(mktemp)
            cp "$DOTENV" "$tmp"
            rm -f "$DOTENV"
        fi
        mv "$DIR/.env" "$DOTENV"
        if [[ -n $tmp ]]; then
            import_app_env "$tmp"
            rm -f "$tmp"
            tmp=""
        fi
    fi

    if ! is_file "$DOTENV"; then
        fresh=1
        cp "$DIR/.env.example" "$DOTENV"
    elif ! grep -q '^JWT_SECRET=' "$DOTENV"; then
        # Old app-only .env: replace with the stack template, keep app keys.
        fresh=1
        tmp=$(mktemp)
        cp "$DOTENV" "$tmp"
        cp "$DIR/.env.example" "$DOTENV"
        printf '\n# App container (compose.yml)\n' >> "$DOTENV"
        import_app_env "$tmp"
        rm -f "$tmp"
    fi

    ln -sfn "$DOTENV" "$DIR/.env"
    append_app_env

    if ((fresh)); then
        info "Generating secrets in $DOTENV"
        ( cd "$DIR" && sh utils/generate-keys.sh --update-env >/dev/null )

        # Optional ES256 pair + opaque sb_publishable_/sb_secret_ keys.
        # Needs node >= 16 or a working docker socket; silent on failure, the
        # warning below says what to do.
        ( cd "$DIR" && sh utils/add-new-auth-keys.sh --update-env >/dev/null 2>&1 ) \
            || warn "Asymmetric keys not generated (needs node >= 16 or docker); legacy HS256 keys still work.
Install node or fix docker access, then run:
  cd $DIR && sh utils/add-new-auth-keys.sh --update-env"
    fi

    # Compose control vars stay out of the shared .env: `docker compose` in
    # this folder reads the same file, and COMPOSE_FILE/COMPOSE_PROJECT_NAME
    # would point it at the stack's compose file and project name. run_stack
    # exports COMPOSE_PROJECT_NAME for the stack instead.
    env_unset COMPOSE_PROJECT_NAME
    env_unset COMPOSE_FILE
}

##
# @brief Read a value from the stack's .env, with a fallback.
#
# @param var Env var name (e.g. API_GW_HTTP_PORT).
# @param default Value returned when the key is absent or empty.
##
env_value() {
    local value
    value=$(sed -n "s/^$1=//p" "$DIR/.env" 2>/dev/null | tail -n1)
    printf '%s\n' "${value:-$2}"
}

##
# @brief Check whether a TCP port is already listening on the host.
#
# @param port Port number to test.
# @return 0 if something is listening, 1 otherwise.
##
port_busy() {
    if has_cmd ss; then
        ss -ltnH "sport = :$1" 2>/dev/null | grep -q .
    else
        ( exec 3<>"/dev/tcp/127.0.0.1/$1" ) 2>/dev/null
    fi
}

##
# @brief Check whether a service is in the selected service list.
#
# @param service Service name.
# @param ... Selected services; empty means all of them.
# @return 0 if selected, 1 otherwise.
##
service_selected() {
    local service=$1
    shift
    (($#)) || return 0
    local s
    for s in "$@"; do
        [[ $s == "$service" ]] && return 0
    done
    return 1
}

##
# @brief Warn about published ports that are already taken on the host.
#
# Only ports of the selected services are checked: api-gw publishes the HTTP
# port, supavisor publishes Postgres and the pooler. Does not fail: on a re-run
# of `up` the listener is usually this stack's own container. Otherwise the
# warning names the .env key to change.
#
# @param ... Selected services; empty checks every service.
##
check_ports() {
    local checks=() var port var_port

    service_selected api-gw "$@" &&
        checks+=("API_GW_HTTP_PORT:$(env_value API_GW_HTTP_PORT "$(env_value KONG_HTTP_PORT 8000)")")
    if service_selected supavisor "$@"; then
        checks+=("POSTGRES_PORT:$(env_value POSTGRES_PORT 5432)")
        checks+=("POOLER_PROXY_PORT_TRANSACTION:$(env_value POOLER_PROXY_PORT_TRANSACTION 6543)")
    fi

    for var_port in "${checks[@]}"; do
        var=${var_port%%:*}
        port=${var_port##*:}
        if port_busy "$port"; then
            warn "Host port $port is already in use (published by $var).
If that is not this stack (or leftovers from a failed start), change $var in $DIR/.env and retry."
        fi
    done
}

##
# @brief Print endpoints, shared network and where the secrets live.
#
# @param ... Selected services; empty means the full stack.
##
report() {
    local http pg pooler studio_line pg_line
    http=$(env_value API_GW_HTTP_PORT "$(env_value KONG_HTTP_PORT 8000)")
    pg=$(env_value POSTGRES_PORT 5432)
    pooler=$(env_value POOLER_PROXY_PORT_TRANSACTION 6543)

    if service_selected studio "$@"; then
        studio_line="  Studio      http://localhost:$http (basic auth)
"
    else
        studio_line=""
    fi

    if service_selected supavisor "$@"; then
        pg_line="  Postgres    localhost:$pg (session pooler) / $pooler (transaction)"
    else
        pg_line="  Postgres    internal only — docker exec -it supabase-db psql -U postgres"
    fi

    cat <<EOF

Supabase is running.

${studio_line}  API         http://localhost:$http/rest/v1
${pg_line}
  Network     $(network)   <- app containers join this

  Stack dir   $DIR
  Env file    $DOTENV   (stack + app, gitignored)
  Secrets     ./$CLI_NAME secrets

  The app container in this folder connects with:
    SUPABASE_URL=http://kong:8000
EOF
}

##
# @brief Fetch the stack, generate secrets on first run, and start it.
#
# @param ... Optional service names to start instead of the whole stack.
##
up() {
    require_docker
    require_cmd git

    fetch_stack
    ensure_env
    check_ports "$@"

    info "Pulling images"
    pull_images "$@"
    info "Starting stack"
    run_stack start "$@"
    report "$@"
}

##
# @brief Start only the core services: db, auth, rest and the API gateway.
#
# Skips Studio, meta, realtime, storage, imgproxy, functions and supavisor —
# roughly half the images and no host port for Postgres.
##
minimal() {
    up db auth rest api-gw
}

##
# @brief Stop the stack, keeping all data.
##
down() {
    require_docker
    require_stack
    run_stack stop
}

##
# @brief Show the status of the stack containers.
##
status() {
    require_docker
    require_stack
    run_stack status
}

##
# @brief Follow logs for every service, or one named service.
#
# @param ... Optional service name (e.g. db, auth, studio).
##
logs() {
    require_docker
    require_stack
    run_stack logs "$@"
}

##
# @brief Print the dashboard password and API keys from the stack's .env.
##
secrets() {
    require_docker
    require_stack
    run_stack secrets
}

##
# @brief Re-fetch the pinned tag, pull newer images, and recreate containers.
#
# @param ... Optional service names; empty updates the whole stack.
##
update() {
    require_docker
    require_cmd git
    fetch_stack
    ensure_env
    check_ports "$@"
    info "Pulling images"
    pull_images "$@"
    info "Recreating containers"
    run_stack recreate "$@"
    report "$@"
}

##
# @brief Stop the stack and delete all data. Asks for confirmation.
##
reset() {
    require_docker
    require_stack
    ( trap - ERR; cd "$DIR" && sh reset.sh )
}

main() {
    cli_init "supa.sh" "0.2.0" "Self-hosted Supabase on Docker (official compose stack)"
    cli_add up "Start full stack, or [service...]" up
    cli_add minimal "Start only db, auth, rest, api-gw" minimal
    cli_add down "Stop stack, keep data" down
    cli_add status "Container status" status
    cli_add logs "Follow logs [service]" logs
    cli_add secrets "Show dashboard password and API keys" secrets
    cli_add update "Re-fetch tag, pull images, recreate [service...]" update
    cli_add reset "Stop and delete all data" reset

    # Do NOT call cli_run in an `||`/`&&` list or an `if` test: bash disables
    # errexit for the whole call tree in that context, so a handler would keep
    # going after a failed command. Handle the exit-1 usage cases here instead.
    local cmd=${1:-}
    if [[ -z $cmd || -z ${CLI_COMMANDS[$cmd]:-} ]]; then
        case $cmd in
            help | -h | --help | version | -v | --version)
                cli_run "$@"
                exit 0
                ;;
            "")
                cli_usage
                exit 1
                ;;
            *)
                err "Unknown command: $cmd"
                cli_usage >&2
                exit 1
                ;;
        esac
    fi
    cli_run "$@"
}

main "$@"
