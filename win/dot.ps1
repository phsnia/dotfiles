# dot.ps1 - keep the packages in packages.conf installed and up to date (Windows dot.sh).
#
# Manifest: packages.conf, INI-style sections [scoop] [winget] [mise].
# Lock:     packages.lock, "name=version" per package, written by update/lock.
#           Commit it: install reproduces it where the version is still
#           available, prune removes what left the manifest.
#
#   .\dot.ps1 init | install | update | lock
# Run bootstrap.ps1 first: it installs scoop and winget.

. "$PSScriptRoot\ps1\hmw\kernel\cli.ps1"

$Manifest = Join-Path $PSScriptRoot 'packages.conf'
$Lock = Join-Path $PSScriptRoot 'packages.lock'
$Tools = 'scoop', 'winget', 'mise'

# --- Manifest and lock -------------------------------------------------------

# Entries of one tool in a manifest or lock file (a missing file has none).
function read_entries([string]$File, [string]$Tool) {
    if (-not (is_file $File)) { return }
    $section = ''
    foreach ($line in Get-Content -LiteralPath $File) {
        $text = ($line -replace '#.*').Trim()
        if ($text -match '^\[(.+)\]$') { $section = $Matches[1] }
        elseif ($text -and $section -eq $Tool) {
            $id, $version = $text -split '=', 2
            [pscustomobject]@{ Id = $id; Version = $version }
        }
    }
}

# id -> version of everything a tool has installed. Throws when it cannot tell,
# so a failed query is never mistaken for "nothing installed".
function get_installed([string]$Tool) {
    $map = @{}
    if ($Tool -eq 'scoop') {
        $json = (scoop export) -join "`n" | ConvertFrom-Json -ErrorAction Stop
        foreach ($app in $json.apps) { if ($app.Info -notmatch 'failed') { $map[$app.Name] = $app.Version } }
    } elseif ($Tool -eq 'mise') {
        $json = mise ls --installed --json | ConvertFrom-Json -ErrorAction Stop
        foreach ($prop in $json.PSObject.Properties) {
            $versions = @($prop.Value | Where-Object installed)
            if (-not $versions) { continue }
            $pick = $versions | Where-Object active | Select-Object -First 1
            if (-not $pick) { $pick = $versions[0] }
            $map[$prop.Name] = $pick.version
        }
    } else {
        $file = Join-Path $env:TEMP "dot_winget_$PID.json"
        try {
            winget export -o $file --include-versions --accept-source-agreements | Out-Null
            if (-not (is_file $file)) { die 'winget export failed' }
            $json = Get-Content -LiteralPath $file -Raw | ConvertFrom-Json -ErrorAction Stop
            foreach ($p in $json.Sources.Packages) { $map[$p.PackageIdentifier] = $p.Version }
        } finally { Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue }
    }
    $map
}

# Listed packages, plus locked ones that left the manifest but are still installed.
function lock_write {
    $lines = foreach ($tool in $Tools) {
        "[$tool]"
        if (-not (tool_usable $tool)) {
            # Keep what the lock already says about a missing tool.
            read_entries $Lock $tool | ForEach-Object { "$($_.Id)=$($_.Version)" }
            continue
        }
        $have = get_installed $tool
        $ids = @(read_entries $Manifest $tool) + @(read_entries $Lock $tool) | ForEach-Object Id | Select-Object -Unique
        foreach ($id in $ids) { if ($have.ContainsKey($id)) { "$id=$($have[$id])" } }
    }
    $lines | Set-Content -LiteralPath $Lock -Encoding ASCII -ErrorAction Stop
    ok "Wrote $Lock"
}

# --- Package managers --------------------------------------------------------

function tool_usable([string]$Tool) {
    if (has_cmd $Tool) { return $true }
    warn "$Tool is not available on PATH; run bootstrap.ps1; skipping"
    $false
}

# Install at the given version, or the latest when none is given.
function install_package([string]$Tool, [string]$Id, [string]$Version) {
    if ($Tool -eq 'scoop') {
        $name = if ($Version) { "$Id@$Version" } else { $Id }
        scoop install $name | Out-Host
    } elseif ($Tool -eq 'mise') {
        $spec = if ($Version) { "$Id@$Version" } else { $Id }
        mise use -g $spec | Out-Host
    } else {
        $pin = if ($Version) { '--version', $Version } else { @() }
        winget install -e --id $Id @pin --accept-source-agreements --accept-package-agreements | Out-Host
    }
}
function remove_package([string]$Tool, [string]$Id) {
    if ($Tool -eq 'scoop') { scoop uninstall $Id | Out-Host }
    elseif ($Tool -eq 'mise') { mise unuse -g $Id | Out-Host }
    else { winget uninstall -e --id $Id --accept-source-agreements | Out-Host }
}
function upgrade_package([string]$Tool, [string]$Id) {
    if ($Tool -eq 'scoop') { scoop update $Id | Out-Host; return }
    if ($Tool -eq 'mise') { mise upgrade $Id | Out-Host; return }
    winget upgrade -e --id $Id --accept-source-agreements --accept-package-agreements | Out-Host
    # -1978335189: no applicable upgrade.
    if ($LASTEXITCODE -notin 0, -1978335189) { warn "winget: failed to upgrade $Id (exit code $LASTEXITCODE)" }
}

# --- Commands ----------------------------------------------------------------

# Uninstall packages recorded in the lock but no longer listed.
function prune_tool([string]$Tool) {
    $listed = @(read_entries $Manifest $Tool | ForEach-Object Id)
    $extra = @(read_entries $Lock $Tool | Where-Object { $_.Id -notin $listed })
    if (-not $extra -or -not (tool_usable $Tool)) { return }
    $have = get_installed $Tool
    foreach ($e in $extra) {
        if (-not $have.ContainsKey($e.Id)) { continue }
        info "Removing $Tool package no longer in packages.conf: $($e.Id)"
        remove_package $Tool $e.Id
    }
}

# Install what is missing. $Pin follows the lock; a version difference only warns.
function install_tool([string]$Tool, [bool]$Pin) {
    $listed = @(read_entries $Manifest $Tool)
    if (-not $listed -or -not (tool_usable $Tool)) { return }
    $locked = @{}
    if ($Pin) { read_entries $Lock $Tool | ForEach-Object { $locked[$_.Id] = $_.Version } }

    $have = get_installed $Tool
    $missing = @($listed | Where-Object { -not $have.ContainsKey($_.Id) })
    foreach ($e in $missing) {
        $want = $locked[$e.Id]
        info "Installing $Tool package: $($e.Id) $want"
        install_package $Tool $e.Id $want
        # The locked version may be gone: fall back to the latest.
        if ($want -and -not (get_installed $Tool).ContainsKey($e.Id)) { install_package $Tool $e.Id }
    }
    if ($missing) { $have = get_installed $Tool }

    foreach ($e in $listed) {
        if (-not $have.ContainsKey($e.Id)) { warn "$Tool`: failed to install $($e.Id)"; continue }
        if (-not $Pin) { continue }
        $want = $locked[$e.Id]
        if (-not $want) { warn "$Tool`: $($e.Id) ($($have[$e.Id])) is not in packages.lock; run '.\dot.ps1 lock'" }
        elseif ($have[$e.Id] -ne $want) { warn "$Tool`: $($e.Id) is $($have[$e.Id]), packages.lock wants $want" }
    }
}

function sync_packages([bool]$Pin) {
    foreach ($tool in $Tools) { prune_tool $tool }
    foreach ($tool in $Tools) { install_tool $tool $Pin }
}

# What dot.ps1 itself needs beyond scoop and winget: git and the scoop buckets.
function dot_init {
    require_cmd scoop winget
    if (-not (has_cmd git)) { scoop install git | Out-Host }
    require_cmd git
    $buckets = @(scoop bucket list | ForEach-Object Name)
    foreach ($b in 'extras', 'versions', 'java') { if ($b -notin $buckets) { scoop bucket add $b | Out-Host } }
    # Git's bash, not the WSL launcher that `bash` may resolve to; exec-path is <git>\mingw64\libexec\git-core.
    $bash = Join-Path (git --exec-path) '..\..\..\bin\bash.exe'
    & $bash (Join-Path $PSScriptRoot '..\.agents\script.sh') | Out-Host
    ok 'Done.'
}

function dot_install { sync_packages $true; ok 'Done.' }

function dot_update {
    if (tool_usable scoop) { scoop update | Out-Host }
    sync_packages $false
    foreach ($tool in $Tools) {
        if (-not (tool_usable $tool)) { continue }
        $have = get_installed $tool
        foreach ($e in read_entries $Manifest $tool) { if ($have.ContainsKey($e.Id)) { upgrade_package $tool $e.Id } }
    }
    lock_write
    ok 'Done.'
}

# Dot-sourcing (tests) only defines the functions.
if ($MyInvocation.InvocationName -eq '.') { return }

require_file $Manifest
cli_init 'dot.ps1' '0.1.0' 'Windows packages listed in packages.conf.'
cli_add init    'Install git and the scoop buckets, sync .agents skills to Claude' 'dot_init'
cli_add install 'Install what packages.lock says (a mismatch only warns)'      'dot_install'
cli_add update  'Upgrade, install missing, prune removed, rewrite the lock'   'dot_update'
cli_add lock    'Rewrite packages.lock from what is installed now'             'lock_write'
cli_run @args
