# /// Event ///
# Register function names (or script blocks) on a named event; emit calls them in order.

$global:HMW_EVENTS = @{}

##
# @brief Register a function name or script block on an event.
# @param Name Event name.
# @param Callback Listener.
# @return False when either argument is empty.
##
function event_on([string]$Name, $Callback) {
    if (-not $Name -or -not $Callback) { return $false }
    $global:HMW_EVENTS[$Name] = @($global:HMW_EVENTS[$Name] | Where-Object { $_ }) + $Callback
    $true
}

##
# @brief Call every listener in registration order.
# @param args Event name, then listener arguments.
##
function event_emit {
    $name, $rest = $args
    $rest = @($rest)
    if ($args.Count -lt 2) { $rest = @() }
    foreach ($cb in $global:HMW_EVENTS[$name]) { if ($cb) { & $cb @rest } }
}

##
# @brief Check whether an event has a listener.
# @param Name Event name.
# @return True if it has one.
##
function event_has([string]$Name)   { [bool]$global:HMW_EVENTS[$Name] }

##
# @brief Remove every listener of an event.
# @param Name Event name.
##
function event_clear([string]$Name) { $global:HMW_EVENTS.Remove($Name) }
