. "$PSScriptRoot\..\kernel\unity.ps1"

$tmp = Join-Path $env:TEMP "hmw_core_$PID"

function test_platform { assert_eq windows (platform) }
function test_require_platform { assert_ok { require_platform linux windows }; assert_fail { require_platform plan9 } }
function test_cmd { assert_ok { has_cmd powershell }; assert_fail { has_cmd hmw_no_such }; assert_fail { require_cmd hmw_no_such } }
function test_die { assert_fail { die boom } }
function test_fs {
    ensure_dir "$tmp\a [1]"
    assert_ok { is_dir "$tmp\a [1]" }
    assert_ok { is_empty "$tmp\a [1]" }
    assert_fail { is_file "$tmp\a [1]" }
    assert_fail { is_empty $tmp }
    assert_fail { exists '' }
    assert_fail { require_file "$tmp\nope" }
}

$passed = unity_run
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
if (-not $passed) { exit 1 }
