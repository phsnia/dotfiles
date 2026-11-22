#!/usr/bin/env bash

##
# @brief Calculate the sum of two integers.
#
# Adds two integer arguments and returns the result.
#
# @param a First integer.
# @param b Second integer.
#
# @return The sum of a and b.
#
# @note Bash function return values are limited to exit status
#       values (0–255). Use stdout to return arbitrary integers.
##
sum() {
    local a=$1
    local b=$2
    local result=$((a + b))

    echo "$result"
}