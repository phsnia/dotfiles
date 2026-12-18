#!/usr/bin/env bash
# Fetch two mock API endpoints one after the other (sync), then at the same
# time (async), and compare how long each run takes.

source "$(dirname -- "${BASH_SOURCE[0]}")/time.sh"
source "$(dirname -- "${BASH_SOURCE[0]}")/json.sh"

API=${API:-https://jsonplaceholder.typicode.com}

task_a() {
    local body
    body=$(curl -fsS -m 10 "$API/posts/1") || return 1
    echo "post title: $(json_get "$body" title)"
}

task_b() {
    local body
    body=$(curl -fsS -m 10 "$API/users/1") || return 1
    echo "user name:  $(json_get "$body" name)"
}

timed() {
    local start rc=0
    start=$(time_ms)
    "$1" || rc=$?
    echo "$1 took $(($(time_ms) - start))ms (exit $rc)"
    return "$rc"
}

sync() {
    local total rc=0
    total=$(time_ms)
    timed task_a || rc=1
    timed task_b || rc=1
    echo "total $(($(time_ms) - total))ms"
    return "$rc"
}

async() {
    local total rc=0
    total=$(time_ms)
    timed task_a & local pid_a=$!
    timed task_b & local pid_b=$!

    wait "$pid_a" || rc=1
    wait "$pid_b" || rc=1
    echo "total $(($(time_ms) - total))ms"
    return "$rc"
}

# echo "== sync =="
# sync
echo
echo "== async =="
async
