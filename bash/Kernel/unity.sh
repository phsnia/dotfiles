#!/usr/bin/env bash
# 
# /// Unity ///
# Simple unit testing framework for bash

source "$(dirname -- "${BASH_SOURCE[0]}")/core.sh"

##
# @brief Fail the current test unless two strings are equal.
#
# @param expected Expected value.
# @param actual Actual value.
##
assert_eq() {
    [[ $1 == "$2" ]] && return 0
    err "expected '$1', got '$2'"
    exit 1
}

##
# @brief Fail the current test unless the command succeeds.
#
# @param ... Command and arguments to run.
##
assert_ok() {
    "$@" || { err "expected success: $*"; exit 1; }
}

##
# @brief Fail the current test unless the command fails.
#
# @param ... Command and arguments to run.
##
assert_fail() {
    ! "$@" || { err "expected failure: $*"; exit 1; }
}

##
# @brief Run every function named `test_*` and print a summary.
#
# Each test runs in its own subshell, so state never leaks between tests.
# A failed assert aborts its test; otherwise a test passes when it returns 0.
#
# @return 0 when all tests pass, 1 otherwise.
##
unity_run() {
    local t pass=0 fail=0

    for t in $(compgen -A function test_); do
        if ( "$t" ); then
            ok "$t"; pass=$((pass + 1))
        else
            err "FAIL $t"; fail=$((fail + 1))
        fi
    done

    info "$pass passed, $fail failed"
    ((fail == 0))
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    test_eq_pass()    { assert_eq a a; }
    test_eq_fail()    { ! ( assert_eq a b ) 2>/dev/null; }
    test_ok_pass()    { assert_ok true; }
    test_ok_fail()    { ! ( assert_ok false ) 2>/dev/null; }
    test_fail_pass()  { assert_fail false; }
    test_fail_fail()  { ! ( assert_fail true ) 2>/dev/null; }
    test_isolated()   { X=1; }
    test_isolation()  { [[ -z ${X:-} ]]; }
    unity_run
fi
