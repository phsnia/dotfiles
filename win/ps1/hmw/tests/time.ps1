. "$PSScriptRoot\..\kernel\unity.ps1"
. "$PSScriptRoot\..\kernel\time.ps1"

function test_now   { assert_ok { [Math]::Abs((time_ms) / 1000 - (time_now)) -le 2 } }
function test_format {
    assert_eq '1970-01-02 00:00:00' (time_format '%Y-%m-%d %H:%M:%S' 86400 -Utc)
    assert_eq '100% 0' (time_format '100%% %s' 0)
    assert_ok { (time_date) -match '^\d{4}-\d\d-\d\d$' }
    assert_fail { time_format '%Q' 0 }
}
function test_since { assert_ok { (time_since ((time_now) - 5)) -in 5, 6 } }
function test_human {
    assert_eq 0s (time_human 0); assert_eq 59s (time_human 59); assert_eq 1m (time_human 60)
    assert_eq '1d 1h 1m 1s' (time_human 90061); assert_eq '2d 5s' (time_human 172805)
}

if (-not (unity_run)) { exit 1 }
