#!/usr/bin/env bash

source "$(dirname -- "${BASH_SOURCE[0]}")/core.sh"

##
# @brief Extract a value from a flat JSON object by key.
#
# Prints the raw value: string contents (unquoted) or the literal for
# numbers, booleans and null.
#
# @param json  JSON object string.
# @param key   Key to look up.
# @return 0 on success, 1 when the key is not found.
##
# shortcut: first "key": match wins, so a key quoted inside a string value can
# fool it; nested values and \uXXXX are unsupported. Use jq past that.
json_get() {
    local key=${2//[^[:alnum:]_]/\\&}
    local re="\"$key\"[[:space:]]*:[[:space:]]*(\"(([^\"\\\\]|\\\\.)*)\"|[^,}[:space:]]+)"
    [[ $1 =~ $re ]] || { err "json_get: key not found: $2"; return 1; }

    local v=${BASH_REMATCH[1]}
    [[ $v == \"* ]] || { printf '%s' "$v"; return 0; }

    v=${BASH_REMATCH[2]}
    v=${v//\\n/$'\n'} v=${v//\\t/$'\t'} v=${v//\\r/$'\r'} v=${v//\\\"/\"} v=${v//\\\\/\\}
    printf '%s' "$v"
}

# if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
#     source "$(dirname -- "${BASH_SOURCE[0]}")/cli.sh"
#     _json_cmd_get() {
#         [[ $# -ge 2 ]] || { err "usage: $(basename "$0") get <json> <key>"; return 1; }
#         json_get "$1" "$2"
#     }
#     cli_init "$(basename "$0")" "0.1.0" "JSON value extractor."
#     cli_add get "Extract a value from a JSON object: get <json> <key>" _json_cmd_get
#     cli_run "$@"
# fi
