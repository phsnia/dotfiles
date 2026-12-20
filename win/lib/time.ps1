# time.ps1 — time helpers shared by the Windows scripts.
#
# Dot-sourced, stateless like common.ps1.

# Format a duration in seconds as a short human string: "1d 2h 3m 4s".
# Zero units are omitted; unknown or negative input prints "--".
#
# @param {double} Seconds - Duration to format.
# @return {string} Human-readable duration.
# @example
#   Format-Duration 125
function Format-Duration {
    param([double]$Seconds)

    if ([double]::IsNaN($Seconds) -or [double]::IsInfinity($Seconds) -or $Seconds -lt 0) { return '--' }
    $s = [long][math]::Ceiling($Seconds)
    $d = [long][math]::Floor($s / 86400)
    $h = [long][math]::Floor(($s % 86400) / 3600)
    $m = [long][math]::Floor(($s % 3600) / 60)
    $s = $s % 60

    $parts = @()
    if ($d) { $parts += "${d}d" }
    if ($h) { $parts += "${h}h" }
    if ($m) { $parts += "${m}m" }
    if ($s -or -not $parts) { $parts += "${s}s" }
    return $parts -join ' '
}
