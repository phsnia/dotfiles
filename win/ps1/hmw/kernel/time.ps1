# /// Time ///

##
# @brief Print the current Unix time in seconds.
##
function time_now { [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }

##
# @brief Print the current Unix time in milliseconds.
##
function time_ms  { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }

##
# @brief Same as time_now.
##
function time_timestamp    { time_now }

##
# @brief Same as time_ms.
##
function time_timestamp_ms { time_ms }

##
# @brief Format a Unix time. Supports %Y %m %d %H %M %S %s %%.
# @param Format strftime format.
# @param Epoch Unix seconds, default now.
# @param Utc Use UTC instead of local time.
##
function time_format {
    param([string]$Format, $Epoch, [switch]$Utc)
    if ($null -eq $Epoch) { $Epoch = time_now }
    $t = [DateTimeOffset]::FromUnixTimeSeconds([long]$Epoch)
    if (-not $Utc) { $t = $t.ToLocalTime() }
    [regex]::Replace($Format, '%(.)', {
        param($m)
        $k = $m.Groups[1].Value
        $net = switch -CaseSensitive ($k) { 'Y' {'yyyy'} 'm' {'MM'} 'd' {'dd'} 'H' {'HH'} 'M' {'mm'} 'S' {'ss'} }
        if ($net) { return $t.ToString($net, [Globalization.CultureInfo]::InvariantCulture) }
        if ($k -ceq '%') { return '%' }
        if ($k -ceq 's') { return "$Epoch" }
        throw "time_format: unsupported directive %$k"
    })
}

##
# @brief Format the current time.
# @param Format strftime format, default %Y-%m-%d.
##
function time_date([string]$Format = '%Y-%m-%d') { time_format ($Format -replace '^\+', '') }

##
# @brief Print the seconds elapsed since a Unix time.
# @param Start Unix time in seconds.
##
function time_since([long]$Start) { (time_now) - $Start }

##
# @brief Print a duration as 1d 2h 3m 4s.
# @param Seconds Non-negative whole seconds.
##
function time_human([long]$Seconds) {
    $parts = @()
    $d = [Math]::Floor($Seconds / 86400)
    $h = [Math]::Floor($Seconds % 86400 / 3600)
    $m = [Math]::Floor($Seconds % 3600 / 60)
    $s = $Seconds % 60
    if ($d) { $parts += "${d}d" }
    if ($h) { $parts += "${h}h" }
    if ($m) { $parts += "${m}m" }
    if ($s -or -not $parts) { $parts += "${s}s" }
    $parts -join ' '
}
