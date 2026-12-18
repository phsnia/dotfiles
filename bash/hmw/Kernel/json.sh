#!/usr/bin/env bash
#
# /// JSON ///
#

source "$(dirname -- "${BASH_SOURCE[0]}")/core.sh"

_J=""        # JSON text being walked
_JP=0        # cursor position
_JSON_VAL="" # out-param for _json_str (avoids subshell state loss)

##
# @brief Check if a string is a directory path.
##
_json_eof() { (( _JP >= ${#_J} )); }
##
# @brief Check if a string is a directory path.
##
_json_adv() { _JP=$((_JP + 1)); }
##
# @brief Check if a string is a directory path.
##
_json_ws()  { while ! _json_eof && [[ ${_J:_JP:1} == [[:space:]] ]]; do _json_adv; done; }

# Read a quoted string into _JSON_VAL, leaving the cursor after it.
_json_str() {
    _json_adv  # skip opening "
    _JSON_VAL=""
    local c e
    while ! _json_eof; do
        c=${_J:_JP:1}; _json_adv
        case $c in
            '"') return 0 ;;
            \\)
                e=${_J:_JP:1}; _json_adv
                case $e in
                    '"'|\\|/) _JSON_VAL+=$e ;;
                    b) _JSON_VAL+=$'\b' ;;
                    f) _JSON_VAL+=$'\f' ;;
                    n) _JSON_VAL+=$'\n' ;;
                    r) _JSON_VAL+=$'\r' ;;
                    t) _JSON_VAL+=$'\t' ;;
                    *) _JSON_VAL+="\\$e" ;;
                esac ;;
            *) _JSON_VAL+=$c ;;
        esac
    done
    err "json: unterminated string"; return 1
}

# Move the cursor past one value of any type.
_json_skip() {
    _json_ws
    case ${_J:_JP:1} in
        '"') _json_str ;;
        '{'|'[')
            local d=0 c
            while ! _json_eof; do
                c=${_J:_JP:1}
                case $c in
                    '"') _json_str || return 1; continue ;;
                    '{'|'[') d=$((d + 1)) ;;
                    '}'|']') d=$((d - 1)) ;;
                esac
                _json_adv
                ((d)) || return 0
            done
            err "json: unterminated value"; return 1 ;;
        *) while ! _json_eof && [[ ${_J:_JP:1} != [][,}[:space:]] ]]; do _json_adv; done ;;
    esac
}

# Move the cursor to the value of member $1 (object key or array index).
_json_step() {
    local open=${_J:_JP:1} close i=0
    case $open in
        '{') close='}' ;;
        '[') close=']' ;;
        *) return 1 ;;
    esac
    _json_adv
    while :; do
        _json_ws
        [[ ${_J:_JP:1} == "$close" ]] && return 1
        if [[ $open == '[' ]]; then
            [[ $1 =~ ^[0-9]+$ ]] || return 1
        fi
        if [[ $open == '{' ]]; then
            _json_str || return 1
            _json_ws; [[ ${_J:_JP:1} == ':' ]] || return 1
            _json_adv; _json_ws
            [[ $_JSON_VAL == "$1" ]] && return 0
        else
            [[ $i == "$1" ]] && return 0
            i=$((i + 1))
        fi
        _json_skip || return 1
        _json_ws
        [[ ${_J:_JP:1} == ',' ]] && _json_adv
    done
}

# Point the cursor at the value at path $2 in JSON $1 (empty path: the document).
_json_seek() {
    _J=$1 _JP=0
    local path=${2//[/.} s
    path=${path//]/}
    local -a seg
    IFS=. read -ra seg <<< "${path#.}"
    for s in "${seg[@]}"; do
        _json_ws
        _json_step "$s" || { err "json: not found: $2"; return 1; }
    done
    _json_ws
}

##
# @brief Extract a value from JSON by path.
#
# The path is dotted keys and array indexes, e.g. `a.b[0].c`; empty means the
# whole document. Prints a string unquoted and unescaped, and anything else
# (number, boolean, null, object, array) as raw JSON text.
#
# @param json  JSON text.
# @param path  Path to the value.
# @return 0 on success, 1 when the path is not found or the JSON is malformed.
##
# shortcut: keys containing '.', '[' or ']' cannot be addressed, \uXXXX is not
# decoded and the input is not validated. Use jq past that.
json_get() {
    _json_seek "$@" || return 1
    local start=$_JP
    if [[ -n $2 && ${_J:_JP:1} == '"' ]]; then
        _json_str || return 1
        printf '%s' "$_JSON_VAL"
    else
        _json_skip || return 1
        printf '%s' "${_J:start:_JP-start}"
    fi
}

##
# @brief Print the type of the value at a path.
#
# Prints one of: string, number, boolean, null, object, array.
#
# @param json  JSON text.
# @param path  Path to the value; empty means the whole document.
# @return 0 on success, 1 when the path is not found or the value is invalid.
##
json_type() {
    _json_seek "$@" || return 1
    case ${_J:_JP:1} in
        '"') printf string ;;
        '{') printf object ;;
        '[') printf array ;;
        t|f) printf boolean ;;
        n) printf null ;;
        -|[0-9]) printf number ;;
        *) err "json_type: invalid value"; return 1 ;;
    esac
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
