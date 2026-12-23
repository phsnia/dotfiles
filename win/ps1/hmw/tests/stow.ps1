. "$PSScriptRoot\..\kernel\unity.ps1"
. "$PSScriptRoot\..\kernel\stow.ps1"

$tmp = Join-Path $env:TEMP "hmw_stow_$PID"
$STOW_TARGET_DIR = "$tmp\target"
$STOW_BACKUP_DIR = "$tmp\backup"

# Data safety: real folders are backed up every time, and relinking keeps the source.
function test_stow {
    ensure_dir "$tmp\pkg\app"; Set-Content "$tmp\pkg\app\f" new
    ensure_dir "$STOW_TARGET_DIR\app"; Set-Content "$STOW_TARGET_DIR\app\f" old
    stow_dots "$tmp\pkg"
    stow_dots "$tmp\pkg"
    assert_ok { is_link "$STOW_TARGET_DIR\app" }
    assert_eq new (Get-Content "$STOW_TARGET_DIR\app\f")
    assert_eq new (Get-Content "$tmp\pkg\app\f")
    assert_eq old (Get-Content "$(backup_path "$STOW_TARGET_DIR\app")\f")
}

$passed = unity_run
# Drop the junction first so cleanup cannot follow it.
if (is_link "$STOW_TARGET_DIR\app") { (Get-Item "$STOW_TARGET_DIR\app" -Force).Delete() }
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
if (-not $passed) { exit 1 }
