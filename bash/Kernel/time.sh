#!/usr/bin/env bash
#
# /// Time ///
#
# Time helpers built on bash builtins (printf %()T, EPOCHREALTIME), so no
# subprocess is forked. Needs bash 5.0+. Functions print their result with a
# trailing newline.

time_timestamp() {
    date +%s
}

time_timestamp_ms() {
    date +%s%3N
}

time_date() {
    date "${1:-+%Y-%m-%d}"
}

##
# @brief Print the current Unix time in seconds.
##
time_now() {
    printf '%(%s)T\n' -1
}

##
# @brief Print the current Unix time in milliseconds.
##
time_ms() {
    local us=${EPOCHREALTIME//[.,]/}
    printf '%s\n' $((us / 1000))
}

##
# @brief Print a Unix time using a strftime format.
#
# @param format strftime format, e.g. `%Y-%m-%d %H:%M:%S`.
# @param epoch Optional Unix time in seconds; defaults to now.
##
# shortcut: the format must not contain ')'.
time_format() {
    printf "%($1)T\n" "${2:--1}"
}

##
# @brief Print the seconds elapsed since a Unix time.
#
# @param start Unix time in seconds, as printed by `time_now`.
##
time_since() {
    printf '%s\n' $((EPOCHSECONDS - $1))
}

##
# @brief Print a duration in seconds as `1d 2h 3m 4s`.
#
# Zero units are omitted, and zero seconds prints `0s`.
#
# @param seconds Non-negative whole number of seconds.
##
# shortcut: negative or non-integer input is not handled.
time_human() {
    local s=$1 out= d h m
    d=$((s / 86400)) h=$((s % 86400 / 3600)) m=$((s % 3600 / 60)) s=$((s % 60))

    ((d)) && out+="${d}d "
    ((h)) && out+="${h}h "
    ((m)) && out+="${m}m "
    if ((s)) || [[ -z $out ]]; then out+="${s}s "; fi
    printf '%s\n' "${out% }"
}
