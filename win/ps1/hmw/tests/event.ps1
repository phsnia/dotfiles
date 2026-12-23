. "$PSScriptRoot\..\kernel\unity.ps1"
. "$PSScriptRoot\..\kernel\event.ps1"
. "$PSScriptRoot\..\kernel\cli.ps1"

function _a { "a:$args" }
function _b { "b:$args" }
function _count { $args.Count }

function test_emit   { event_clear e; [void](event_on e _a); [void](event_on e _b); assert_eq 'a:1 2 b:1 2' (event_emit e 1 2) }
function test_args   { event_clear e; [void](event_on e _count); assert_eq 2 (event_emit e 'x y' z); assert_eq 0 (event_emit e) }
function test_clear  { [void](event_on e _a); event_clear e; assert_fail { event_has e }; assert_eq '' (event_emit e) }
function test_on_bad { assert_fail { event_on '' _a }; assert_fail { event_on e '' } }
function test_cli {
    cli_init t 1.2.3
    cli_add go 'Go' _a
    assert_eq 'a:x y z' (cli_run go 'x y' z)
    assert_eq 'a:' (cli_run go)
    assert_eq 't 1.2.3' (cli_run --version)
    assert_fail { cli_run nope 6>$null }
    assert_fail { cli_run 6>$null }
}

if (-not (unity_run)) { exit 1 }
