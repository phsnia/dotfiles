# scan-size.ps1 — report the largest folders under a path.
#
# Read-only: walks the tree, sums file lengths and prints the biggest
# directories sorted by size. Protected folders are skipped silently.
# A live progress bar shows files done, elapsed time and ETA: files are
# counted first, then measured, so the ETA is based on real progress.
# Reparse points (junctions/symlinks) are not followed.
#
# @example
#   .\scan-size.ps1
#   .\scan-size.ps1 -Path C:\Users\phng -Top 10
#   .\scan-size.ps1 -Path C:\ -Depth 2

[CmdletBinding()]
param(
    [string]$Path = (Get-Location).Path,
    [int]$Top = 15,
    [int]$Depth = 1
)

$ErrorActionPreference = 'SilentlyContinue'
. (Join-Path $PSScriptRoot 'lib\time.ps1')

if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
    Write-Error "Not a directory: $Path"
    exit 1
}

# Count every file under a directory; used to size the progress bar.
function Get-DirFileCount {
    param([string]$Dir)
    $count = 0L
    $stack = [System.Collections.Generic.Stack[string]]::new()
    $stack.Push($Dir)
    while ($stack.Count -gt 0) {
        $d = $stack.Pop()
        try {
            if ([System.IO.File]::GetAttributes($d) -band [System.IO.FileAttributes]::ReparsePoint) { continue }
            foreach ($f in [System.IO.Directory]::EnumerateFiles($d)) { $count++ }
            foreach ($sub in [System.IO.Directory]::EnumerateDirectories($d)) { $stack.Push($sub) }
        } catch { }
    }
    return $count
}

# Sum file lengths under a directory while advancing shared progress.
function Measure-DirBytes {
    param(
        [string]$Dir,
        [long]$TotalFiles,
        [hashtable]$Progress,
        [int]$ProgressId,
        [string]$Label
    )
    $bytes = 0L
    $stack = [System.Collections.Generic.Stack[string]]::new()
    $stack.Push($Dir)
    while ($stack.Count -gt 0) {
        $d = $stack.Pop()
        try {
            if ([System.IO.File]::GetAttributes($d) -band [System.IO.FileAttributes]::ReparsePoint) { continue }
            foreach ($f in [System.IO.Directory]::EnumerateFiles($d)) {
                try { $bytes += [System.IO.FileInfo]::new($f).Length } catch { }
                $Progress.Done++
                if ($Progress.Clock.ElapsedMilliseconds - $Progress.LastUpdate -ge 150) {
                    $Progress.LastUpdate = $Progress.Clock.ElapsedMilliseconds
                    $elapsed = $Progress.Clock.Elapsed.TotalSeconds
                    $remaining = [math]::Max($TotalFiles - $Progress.Done, 0)
                    $eta = if ($Progress.Done -gt 0) { $elapsed * $remaining / $Progress.Done } else { 0 }
                    $pct = if ($TotalFiles -gt 0) { 100 * $Progress.Done / $TotalFiles } else { 100 }
                    Write-Progress -Id $ProgressId -Activity "Scanning $Label" -Status (
                        '{0:N1} GB · {1:N0} / {2:N0} files · elapsed {3} · ETA {4}' -f
                        ($bytes / 1GB), $Progress.Done, $TotalFiles, (Format-Duration $elapsed), (Format-Duration $eta)
                    ) -PercentComplete ([math]::Min(100, $pct))
                }
            }
            foreach ($sub in [System.IO.Directory]::EnumerateDirectories($d)) { $stack.Push($sub) }
        } catch { }
    }
    return $bytes
}

# Print the Top largest child directories, recursing while Depth allows.
function Show-Largest {
    param([string]$Dir, [int]$Indent)

    $children = @(Get-ChildItem -LiteralPath $Dir -Force -Directory)

    # Phase 1: count files so phase 2 has a real denominator for the ETA.
    $counted = 0L
    for ($i = 0; $i -lt $children.Count; $i++) {
        $counted += Get-DirFileCount -Dir $children[$i].FullName
        Write-Progress -Id $Indent -Activity "Counting files in $Dir" -Status (
            '{0:N0} files found · elapsed {1}' -f $counted, (Format-Duration $ProgressClock.Elapsed.TotalSeconds)
        ) -PercentComplete (($i + 1) * 100 / [math]::Max($children.Count, 1))
    }
    Write-Progress -Id $Indent -Activity "Counting files in $Dir" -Completed
    $totalFiles = $counted

    # Phase 2: measure each child and show progress with ETA.
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $progress = @{ Done = 0L; Clock = $clock; LastUpdate = -1000L }
    $results = foreach ($c in $children) {
        $bytes = Measure-DirBytes -Dir $c.FullName -TotalFiles $totalFiles -Progress $progress -ProgressId $Indent -Label $Dir
        [PSCustomObject]@{ Name = $c.Name; Path = $c.FullName; Bytes = $bytes }
    }
    Write-Progress -Id $Indent -Activity "Scanning $Dir" -Completed

    foreach ($c in ($results | Sort-Object Bytes -Descending | Select-Object -First $Top)) {
        '{0}{1,8:N2} GB  {2}' -f (' ' * $Indent), ($c.Bytes / 1GB), $c.Name
        if (($Indent / 2) + 1 -lt $Depth) { Show-Largest -Dir $c.Path -Indent ($Indent + 2) }
    }
}

$ProgressClock = [System.Diagnostics.Stopwatch]::StartNew()
"== $Path =="
Show-Largest -Dir $Path -Indent 0
'Done in {0}' -f (Format-Duration $ProgressClock.Elapsed.TotalSeconds) | Write-Host
