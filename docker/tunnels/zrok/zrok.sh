#!/usr/bin/env bash
#
# zrok.sh — run the zrok2 CLI in Docker with this stack's config and state.
#
#   ./zrok.sh list names
#   ./zrok.sh create name 1panel
#   ./zrok.sh share public http://localhost:10086 -n public:1panel
#
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/../../../bash/hmw/Kernel/core.sh"
trap_errors

require_cmd docker
[[ -f "$ROOT/.env" ]] || die "Missing $ROOT/.env"

env_get() {
    sed -n "s/^$1=//p" "$ROOT/.env" | tail -n1
}

main() {
    local container image volume
    container=$(env_get CONTAINER_NAME)
    container=${container:-zrok}

    if docker inspect "$container" >/dev/null 2>&1; then
        image=$(docker inspect -f '{{.Config.Image}}' "$container")
        volume=$(docker inspect -f \
            '{{range .Mounts}}{{if eq .Destination "/home/ziggy"}}{{.Name}}{{end}}{{end}}' \
            "$container")
    else
        image=$(env_get APP_IMAGE)
        image=${image:-openziti/zrok2:2.0.12}
        volume=$(docker volume ls -q | grep -m1 '_zrok_data$' || true)
    fi

    image=${image:-openziti/zrok2:2.0.12}
    volume=${volume:-docker_zrok_data}

    local -a tty=()
    if [[ -t 0 && -t 1 ]]; then
        tty=(-it)
    fi

    exec docker run --rm "${tty[@]}" \
        --network host \
        --env-file "$ROOT/.env" \
        -v "$volume:/home/ziggy" \
        --entrypoint bash \
        "$image" \
        -c 'zrok2-enable >/dev/null && exec zrok2 "$@"' _ "$@"
}

main "$@"
