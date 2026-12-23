# /// Core ///
# Logging, checks, platform and filesystem helpers. Predicates return $true/$false.

##
# @brief Print a green success line.
# @param args Message to print.
##
function ok   { Write-Host '==> ' -NoNewline -ForegroundColor Green;  Write-Host "$args" }

##
# @brief Print a blue informational line.
# @param args Message to print.
##
function info { Write-Host '==> ' -NoNewline -ForegroundColor Blue;   Write-Host "$args" }

##
# @brief Print a warning line to stderr.
# @param args Message to print.
##
function warn { [Console]::Error.WriteLine("==> $args") }

##
# @brief Print an error line to stderr.
# @param args Message to print.
##
function err  { [Console]::Error.WriteLine("==> $args") }

##
# @brief Throw with a message. It does not exit, so an interactive shell survives.
# @param args Message to throw.
##
function die { throw "$args" }

##
# @brief Make every error terminating for the whole session.
##
function trap_errors { $global:ErrorActionPreference = 'Stop' }

##
# @brief Check whether a command exists.
# @param Name Command name.
# @return True if found.
##
function has_cmd([string]$Name) { [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

##
# @brief Throw unless every command exists.
# @param args Command names.
##
function require_cmd { foreach ($c in $args) { if (-not (has_cmd $c)) { die "Require command not found: $c" } } }

##
# @brief Print the platform: linux, macos, windows or unknown.
##
function platform {
    if ($env:OS -eq 'Windows_NT') { 'windows' }
    elseif ($IsLinux) { 'linux' }
    elseif ($IsMacOS) { 'macos' }
    else { 'unknown' }
}

##
# @brief Check whether the platform is Linux.
# @return True on Linux.
##
function is_linux   { (platform) -eq 'linux' }

##
# @brief Check whether the platform is macOS.
# @return True on macOS.
##
function is_macos   { (platform) -eq 'macos' }

##
# @brief Check whether the platform is Windows.
# @return True on Windows.
##
function is_windows { (platform) -eq 'windows' }

##
# @brief Check whether PowerShell runs inside WSL.
# @return True under WSL.
##
function is_wsl     { (is_linux) -and (Test-Path /proc/version) -and ((Get-Content /proc/version -Raw) -match 'microsoft') }

##
# @brief Throw unless the platform is one of the given names.
# @param args Allowed platform names.
##
function require_platform {
    if ($args -notcontains (platform)) { die "Unsupported platform: $(platform) (need: $args)" }
}

##
# @brief Check whether a path is a file.
# @param Path Path to check.
# @return True if it is a file.
##
function is_file([string]$Path) { $Path -and (Test-Path -LiteralPath $Path -PathType Leaf) }

##
# @brief Check whether a path is a directory.
# @param Path Path to check.
# @return True if it is a directory.
##
function is_dir([string]$Path)  { $Path -and (Test-Path -LiteralPath $Path -PathType Container) }

##
# @brief Check whether a path exists.
# @param Path Path to check.
# @return True if it exists.
##
function exists([string]$Path)  { $Path -and (Test-Path -LiteralPath $Path) }

##
# @brief Check whether a path is a symlink or junction, including a dangling one.
# @param Path Path to check.
# @return True if it is a link.
##
function is_link([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    [bool]($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint))
}

##
# @brief Check whether a directory has no entries or a file has no bytes.
# @param Path Path to check.
# @return True if empty, false if not or missing.
##
function is_empty([string]$Path) {
    if (-not (exists $Path)) { return $false }
    if (is_dir $Path) { return -not (Get-ChildItem -LiteralPath $Path -Force | Select-Object -First 1) }
    (Get-Item -LiteralPath $Path -Force).Length -eq 0
}

##
# @brief Create a directory and its missing parents.
# @param Path Directory path.
##
function ensure_dir([string]$Path) {
    # New-Item has no -LiteralPath; the .NET call takes [ ] literally.
    [void][IO.Directory]::CreateDirectory($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path))
}

##
# @brief Throw unless every path is a file.
# @param args File paths.
##
function require_file { foreach ($p in $args) { if (-not (is_file $p)) { die "File not found: $p" } } }

##
# @brief Throw unless every path is a directory.
# @param args Directory paths.
##
function require_dir  { foreach ($p in $args) { if (-not (is_dir $p))  { die "Directory not found: $p" } } }
