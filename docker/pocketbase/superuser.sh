#!/usr/bin/env bash
#
# superuser.sh — create or update the PocketBase superuser in the running container.
#
#   ./superuser.sh                       # default account (from .env, else the built-ins below)
#   ./superuser.sh admin@example.com     # that email, default password
#   ./superuser.sh admin@example.com 'S3cret-pass'
#
# Order of precedence: arguments, then PB_ADMIN_EMAIL / PB_ADMIN_PASSWORD in
# .env, then the built-in defaults. Change the default password after signing in.
DEFAULT_EMAIL="admin@example.com"
DEFAULT_PASSWORD="changeme123"

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/../../bash/hmw/Kernel/core.sh" # ok info warn die has_cmd

env_get() { [[ -f $ROOT/.env ]] && sed -n "s/^$1=//p" "$ROOT/.env" | tail -n1 || true; }

main() {
    has_cmd docker || die "docker is not installed."

    local name email password
    name=$(env_get CONTAINER_NAME)
    name=${name:-pocketbase}
    email=${1:-$(env_get PB_ADMIN_EMAIL)}
    email=${email:-$DEFAULT_EMAIL}
    password=${2:-$(env_get PB_ADMIN_PASSWORD)}
    password=${password:-$DEFAULT_PASSWORD}

    [[ $(docker inspect -f '{{.State.Running}}' "$name" 2>/dev/null) == true ]] ||
        die "container '$name' is not running; start it with: docker compose up -d"

    [[ ${#password} -ge 8 ]] || die "the password needs at least 8 characters."
    [[ $password != "$DEFAULT_PASSWORD" ]] || warn "using the default password; change it after signing in."

    info "Upserting superuser $email"
    # Same data dir and key as `serve`; the default dir would be a separate empty database.
    docker exec "$name" /usr/local/bin/pocketbase --dir=/pb_data --encryptionEnv PB_ENCRYPTION_KEY superuser upsert "$email" "$password"
    ok "Done. Sign in at the admin UI: http://localhost:$(env_get PB_PORT | sed 's/^$/8090/')/_/"
}

main "$@"

# openssl rand -hex 16    
