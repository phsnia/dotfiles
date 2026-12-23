# /// Unity ///
# Tiny test framework: define test_* functions, then call unity_run.

. "$PSScriptRoot\core.ps1"

##
# @brief Fail the test unless two values are equal as strings.
# @param Expected Expected value.
# @param Actual Actual value.
##
function assert_eq($Expected, $Actual) {
    if ("$Expected" -cne "$Actual") { die "expected '$Expected', got '$Actual'" }
}

##
# @brief Run a script block: success means no throw and not false.
# @param Command Script block.
##
function _unity_ok([scriptblock]$Command) {
    try { $r = & $Command } catch { return $false }
    -not ($r -is [bool] -and -not $r)
}

##
# @brief Fail the test unless the script block succeeds.
# @param Command Script block.
##
function assert_ok([scriptblock]$Command)   { if (-not (_unity_ok $Command)) { die "expected success: $Command" } }

##
# @brief Fail the test unless the script block fails.
# @param Command Script block.
##
function assert_fail([scriptblock]$Command) { if (_unity_ok $Command) { die "expected failure: $Command" } }

##
# @brief Run every test_* function. Global state is shared between tests.
# @return True when all pass.
##
function unity_run {
    $pass = 0; $fail = 0
    foreach ($t in Get-ChildItem function:test_*) {
        $why = ''
        try {
            $r = & $t.ScriptBlock
            if ($r -is [bool] -and -not $r) { $why = 'returned false' }
        } catch { $why = "$_" }
        if ($why) { err "FAIL $($t.Name): $why"; $fail++ } else { ok $t.Name; $pass++ }
    }
    info "$pass passed, $fail failed"
    $fail -eq 0
}
