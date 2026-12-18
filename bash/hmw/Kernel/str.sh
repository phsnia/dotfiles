#!/usr/bin/env bash
#
# /// String ///
#
# String helpers. Functions that return a value print it with a trailing
# newline; predicates only set the exit status.

##
# @brief Print the length of a string.
#
# @param str String to measure.
##
str_length() {
    printf '%s\n' "${#1}"
}

##
# @brief Print a string in upper case.
#
# @param str String to convert.
##
str_upper() {
    printf '%s\n' "${1^^}"
}

##
# @brief Print a string in lower case.
#
# @param str String to convert.
##
str_lower() {
    printf '%s\n' "${1,,}"
}

##
# @brief Print a string without leading and trailing whitespace.
#
# @param str String to trim.
##
str_trim() {
    local s=$1
    s=${s#"${s%%[![:space:]]*}"}
    s=${s%"${s##*[![:space:]]}"}
    printf '%s\n' "$s"
}

##
# @brief Check whether a string is empty.
#
# @param str String to check.
# @return 0 if empty, 1 otherwise.
##
str_is_empty() {
    [[ -z $1 ]]
}

##
# @brief Check whether a string starts with a prefix.
#
# @param str String to check.
# @param prefix Prefix to look for.
# @return 0 if it starts with the prefix, 1 otherwise.
##
str_starts_with() {
    [[ $1 == "$2"* ]]
}

##
# @brief Check whether a string ends with a suffix.
#
# @param str String to check.
# @param suffix Suffix to look for.
# @return 0 if it ends with the suffix, 1 otherwise.
##
str_ends_with() {
    [[ $1 == *"$2" ]]
}

##
# @brief Check whether a string contains a substring.
#
# @param str String to search.
# @param sub Substring to look for.
# @return 0 if found, 1 otherwise.
##
str_contains() {
    [[ $1 == *"$2"* ]]
}

##
# @brief Print the index of the last occurrence of a substring.
#
# Prints -1 when the substring is absent, and the string length when the
# substring is empty.
#
# @param str String to search.
# @param sub Substring to look for.
##
str_last_index() {
    local str=$1 sub=$2

    if [[ -z $sub ]]; then
        printf '%s\n' "${#str}"
    elif [[ $str == *"$sub"* ]]; then
        local tail=${str##*"$sub"}
        printf '%s\n' $((${#str} - ${#tail} - ${#sub}))
    else
        printf '%s\n' -1
    fi
}

##
# @brief Print a string with every occurrence of a substring replaced.
#
# An empty search leaves the string unchanged.
#
# @param str String to edit.
# @param search Substring to replace.
# @param replace Replacement text.
##
str_replace() {
    if [[ -z $2 ]]; then
        printf '%s\n' "$1"
    else
        printf '%s\n' "${1//"$2"/"$3"}"
    fi
}

##
# @brief Print the index of the first occurrence of a substring.
#
# Prints -1 when the substring is absent, and 0 when the substring is empty.
#
# @param str String to search.
# @param sub Substring to look for.
##
str_index() {
    if [[ $1 == *"$2"* ]]; then
        local head=${1%%"$2"*}
        printf '%s\n' "${#head}"
    else
        printf '%s\n' -1
    fi
}

##
# @brief Print how many times a substring occurs, without overlap.
#
# An empty substring counts as 0.
#
# @param str String to search.
# @param sub Substring to count.
##
str_count() {
    if [[ -z $2 ]]; then
        printf '%s\n' 0
    else
        local rest=${1//"$2"/}
        printf '%s\n' $(((${#1} - ${#rest}) / ${#2}))
    fi
}

##
# @brief Print part of a string.
#
# A negative start counts from the end.
#
# @param str String to slice.
# @param start Index to start at.
# @param length Optional number of characters; defaults to the rest.
##
str_slice() {
    if (($# > 2)); then
        printf '%s\n' "${1:$2:$3}"
    else
        printf '%s\n' "${1:$2}"
    fi
}

##
# @brief Print a string repeated n times.
#
# @param str String to repeat.
# @param n Number of repetitions.
##
str_repeat() {
    local out= i
    for ((i = 0; i < $2; i++)); do out+=$1; done
    printf '%s\n' "$out"
}

##
# @brief Print items joined by a separator.
#
# @param sep Separator placed between items.
# @param ... Items to join.
##
str_join() {
    local sep=$1 out= first=1 item
    shift
    for item in "$@"; do
        ((first)) || out+=$sep
        out+=$item first=0
    done
    printf '%s\n' "$out"
}

##
# @brief Print the fields of a string, one per line.
#
# An empty separator leaves the string as a single field. Read the result into
# an array with `mapfile -t arr < <(str_split ...)`.
#
# @param str String to split.
# @param sep Separator between fields.
##
str_split() {
    local s=$1 sep=$2
    if [[ -n $sep ]]; then
        while [[ $s == *"$sep"* ]]; do
            printf '%s\n' "${s%%"$sep"*}"
            s=${s#*"$sep"}
        done
    fi
    printf '%s\n' "$s"
}

##
# @brief Print a string padded on the left to a minimum width.
#
# @param str String to pad.
# @param width Minimum width.
# @param char Optional single padding character; defaults to a space.
##
# shortcut: a multi-character pad can overshoot the width.
str_pad_left() {
    local pad=
    while ((${#1} + ${#pad} < $2)); do pad+=${3:- }; done
    printf '%s\n' "$pad$1"
}

##
# @brief Print a string padded on the right to a minimum width.
#
# @param str String to pad.
# @param width Minimum width.
# @param char Optional single padding character; defaults to a space.
##
# shortcut: a multi-character pad can overshoot the width.
str_pad_right() {
    local pad=
    while ((${#1} + ${#pad} < $2)); do pad+=${3:- }; done
    printf '%s\n' "$1$pad"
}

##
# @brief Print a string reversed.
#
# @param str String to reverse.
##
str_reverse() {
    local out= i
    for ((i = ${#1} - 1; i >= 0; i--)); do out+=${1:i:1}; done
    printf '%s\n' "$out"
}

##
# @brief Print a string with its first character in upper case.
#
# The rest of the string is left as is.
#
# @param str String to convert.
##
str_capitalize() {
    printf '%s\n' "${1^}"
}

##
# @brief Print the part of a string matching a regex.
#
# Uses bash `=~`, so the regex is POSIX ERE. Prints the whole match, or capture
# group n when given; an unset group prints an empty line.
#
# @param str String to search.
# @param regex Extended regular expression.
# @param n Optional capture group; defaults to 0 (the whole match).
# @return 0 on a match, 1 otherwise (including an invalid regex).
##
str_match() {
    [[ $1 =~ $2 ]] || return 1
    printf '%s\n' "${BASH_REMATCH[${3:-0}]}"
}
