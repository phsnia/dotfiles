# /// JSON ///
# Path lookup on top of ConvertFrom-Json. Paths are dotted keys and indexes: a.b[0].c
# shortcut: keys containing '.', '[' or ']' cannot be addressed, and keys that
# differ only in case are rejected by ConvertFrom-Json.

. "$PSScriptRoot\core.ps1"

##
# @brief Find the value at a path. Throws when not found.
# @param Json JSON text.
# @param Path Dotted keys and indexes, e.g. a.b[0].c.
# @return Hashtable with a Value entry.
##
function _json_seek([string]$Json, [string]$Path) {
    # Wrapping in an object stops PowerShell unrolling a top-level array.
    $node = (ConvertFrom-Json -InputObject "{`"r`":$Json}" -ErrorAction Stop).r
    foreach ($seg in ($Path -replace '\[', '.' -replace '\]', '').Split('.')) {
        if ($seg -eq '') { continue }
        if ($node -is [array] -and $seg -match '^\d+$' -and [int]$seg -lt $node.Count) {
            $node = $node[[int]$seg]
        } elseif ($node -is [System.Management.Automation.PSCustomObject] -and ($p = $node.PSObject.Properties[$seg])) {
            $node = $p.Value
        } else {
            die "json: not found: $Path"
        }
    }
    @{ Value = $node }
}

##
# @brief Name the JSON type of a parsed value.
# @param Value Parsed value.
##
function _json_kind($Value) {
    if ($null -eq $Value) { 'null' }
    elseif ($Value -is [string] -or $Value -is [datetime]) { 'string' }
    elseif ($Value -is [bool]) { 'boolean' }
    elseif ($Value -is [array]) { 'array' }
    elseif ($Value -is [System.Management.Automation.PSCustomObject]) { 'object' }
    else { 'number' }
}

##
# @brief Print the value at a path: strings unquoted, anything else as compact JSON.
# @param Json JSON text.
# @param Path Path, empty for the whole document.
##
function json_get([string]$Json, [string]$Path) {
    $v = (_json_seek $Json $Path).Value
    if ($v -is [string]) { return $v }
    if ($null -eq $v) { return 'null' }
    ConvertTo-Json -InputObject $v -Compress -Depth 100
}

##
# @brief Print the type at a path: string, number, boolean, null, object or array.
# @param Json JSON text.
# @param Path Path, empty for the whole document.
##
function json_type([string]$Json, [string]$Path) { _json_kind (_json_seek $Json $Path).Value }
