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

test_write_file() {
    local dir; dir=$(mktemp -d)
    assert_ok write_file "$dir/a b.txt" "old content"
    assert_ok write_file "$dir/a b.txt" $'-n %s \\n\nline 2'
    assert_eq $'-n %s \\n\nline 2' "$(read_file "$dir/a b.txt")"
    assert_fail write_file "$dir/missing/a.txt" "x" 2>/dev/null
    rm -r "$dir"
}

test_append_file() {
    local dir; dir=$(mktemp -d)
    assert_ok append_file "$dir/a b.txt" "line 1"
    assert_ok append_file "$dir/a b.txt" '-n %s \n'
    assert_eq $'line 1\n-n %s \\n' "$(read_file "$dir/a b.txt")"
    assert_fail append_file "$dir/missing/a.txt" "x" 2>/dev/null
    rm -r "$dir"
}

test_touch_file() {
    local dir; dir=$(mktemp -d)
    assert_ok touch_file "$dir/a b.txt"
    assert_ok is_empty "$dir/a b.txt"
    write_file "$dir/a b.txt" "keep"
    assert_ok touch_file "$dir/a b.txt"
    assert_eq keep "$(read_file "$dir/a b.txt")"
    assert_fail touch_file "$dir/missing/a.txt" 2>/dev/null
    rm -r "$dir"
}

test_copy_file() {
    local dir; dir=$(mktemp -d)
    write_file "$dir/a b.txt" "new"
    write_file "$dir/c.txt" "old"
    assert_ok copy_file "$dir/a b.txt" "$dir/c.txt"
    assert_eq new "$(read_file "$dir/c.txt")"
    assert_fail copy_file "$dir/missing" "$dir/d.txt"
    assert_fail copy_file "$dir" "$dir/d.txt"
    rm -r "$dir"
}

test_remove_file() {
    local dir; dir=$(mktemp -d)
    touch_file "$dir/a b.txt"
    ln -s "$dir/a b.txt" "$dir/link"
    assert_ok remove_file "$dir/link"
    assert_ok is_file "$dir/a b.txt"
    assert_ok remove_file "$dir/a b.txt"
    assert_fail exists "$dir/a b.txt"
    assert_fail remove_file "$dir/a b.txt"
    assert_fail remove_file "$dir"
    ln -s "$dir/nowhere" "$dir/broken"
    assert_ok remove_file "$dir/broken"
    rmdir "$dir"
}

unity_run
