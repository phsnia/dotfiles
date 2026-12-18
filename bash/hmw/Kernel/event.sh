#!/usr/bin/env bash
#
# /// Event ///
#
# Minimal publish/subscribe: register shell functions on a named event, then
# call them in registration order with event_emit.

declare -A EVENT_LISTENERS=()

##
# @brief Register a function to run when an event is emitted.
#
# Registering the same function twice runs it twice.
#
# @param event Event name.
# @param callback Function to call; its name must not contain spaces.
# @return 1 when either argument is empty.
##
event_on() {
    [[ -n ${1:-} && -n ${2:-} ]] || return 1
    EVENT_LISTENERS[$1]+="${EVENT_LISTENERS[$1]:+ }$2"
}

##
# @brief Call every listener of an event, in registration order.
#
# Does nothing when the event has no listeners.
#
# @param event Event name.
# @param ... Arguments passed to each listener.
# @return The status of the last listener.
##
event_emit() {
    local event=$1 callback
    shift

    for callback in ${EVENT_LISTENERS[$event]:-}; do
        "$callback" "$@"
    done
}

##
# @brief Check whether an event has any listener.
#
# @param event Event name.
# @return 0 if it has a listener, 1 otherwise.
##
event_has() {
    [[ -n ${EVENT_LISTENERS[$1]:-} ]]
}

##
# @brief Remove every listener of an event.
#
# @param event Event name.
##
event_clear() {
    unset 'EVENT_LISTENERS[$1]'
}

worker() {
    echo "Worker started: PID=$BASHPID"
    sleep 3
    echo "Worker finished"
}