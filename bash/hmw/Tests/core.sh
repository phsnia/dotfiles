#!/usr/bin/env bash

source "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/unity.sh"

# Each test runs in its own subshell, so setting OSTYPE here never leaks.

test_platform_linux()       { OSTYPE=linux-gnu;   assert_eq linux "$(platform)"; }
test_platform_linux_musl()  { OSTYPE=linux-musl;  assert_eq linux "$(platform)"; }
test_platform_macos()       { OSTYPE=darwin23.4;  assert_eq macos "$(platform)"; }
test_platform_gitbash()     { OSTYPE=msys;        assert_eq windows "$(platform)"; }
test_platform_cygwin()      { OSTYPE=cygwin;      assert_eq windows "$(platform)"; }
test_platform_freebsd()     { OSTYPE=freebsd14.0; assert_eq bsd "$(platform)"; }
test_platform_unknown()     { OSTYPE=plan9;       assert_eq unknown "$(platform)"; }
test_platform_unset()       { unset OSTYPE;       assert_eq unknown "$(platform)"; }

test_is_linux()             { OSTYPE=linux-gnu;   assert_ok is_linux; }
test_is_linux_no()          { OSTYPE=darwin23;    assert_fail is_linux; }
test_is_macos()             { OSTYPE=darwin23;    assert_ok is_macos; }
test_is_macos_no()          { OSTYPE=linux-gnu;   assert_fail is_macos; }
test_is_windows()           { OSTYPE=msys;        assert_ok is_windows; }
test_is_windows_no()        { OSTYPE=linux-gnu;   assert_fail is_windows; }

test_is_wsl_needs_linux()   { OSTYPE=darwin23;    assert_fail is_wsl; }
test_is_wsl_matches_proc()  {
    OSTYPE=linux-gnu
    if [[ -r /proc/version && $(< /proc/version) == *[Mm]icrosoft* ]]; then
        assert_ok is_wsl
    else
        assert_fail is_wsl
    fi
}

test_require_platform_ok()    { OSTYPE=linux-gnu; assert_ok require_platform linux macos; }
test_require_platform_fail()  { OSTYPE=msys;      assert_fail bash -c 'OSTYPE=msys; source "$1"; require_platform linux macos' _ "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/core.sh" 2>/dev/null; }

unity_run
