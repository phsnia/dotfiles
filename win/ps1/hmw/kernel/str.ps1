# /// String ///
# All comparisons are ordinal and case-sensitive, like the bash library.

##
# @brief Print the length of a string.
# @param Str String to measure.
##
function str_length([string]$Str) { $Str.Length }

##
# @brief Print a string in upper case.
# @param Str String to convert.
##
function str_upper([string]$Str)  { $Str.ToUpper() }

##
# @brief Print a string in lower case.
# @param Str String to convert.
##
function str_lower([string]$Str)  { $Str.ToLower() }

##
# @brief Print a string without leading and trailing whitespace.
# @param Str String to trim.
##
function str_trim([string]$Str)   { $Str.Trim() }

##
# @brief Check whether a string is empty.
# @param Str String to check.
# @return True if empty.
##
function str_is_empty([string]$Str) { $Str.Length -eq 0 }

##
# @brief Check whether a string starts with a prefix.
# @param Str String to check.
# @param Prefix Prefix to look for.
# @return True if it does.
##
function str_starts_with([string]$Str, [string]$Prefix) { $Str.StartsWith($Prefix, [StringComparison]::Ordinal) }

##
# @brief Check whether a string ends with a suffix.
# @param Str String to check.
# @param Suffix Suffix to look for.
# @return True if it does.
##
function str_ends_with([string]$Str, [string]$Suffix)   { $Str.EndsWith($Suffix, [StringComparison]::Ordinal) }

##
# @brief Check whether a string contains a substring.
# @param Str String to search.
# @param Sub Substring to look for.
# @return True if found.
##
function str_contains([string]$Str, [string]$Sub)       { $Str.Contains($Sub) }

##
# @brief Print the first index of a substring, -1 when absent.
# @param Str String to search.
# @param Sub Substring to look for.
##
function str_index([string]$Str, [string]$Sub) { $Str.IndexOf($Sub, [StringComparison]::Ordinal) }

##
# @brief Print the last index of a substring, -1 when absent.
# @param Str String to search.
# @param Sub Substring to look for.
##
function str_last_index([string]$Str, [string]$Sub) {
    if (-not $Sub) { return $Str.Length }
    $Str.LastIndexOf($Sub, [StringComparison]::Ordinal)
}

##
# @brief Replace every occurrence of a substring.
# @param Str String to edit.
# @param Search Substring to replace.
# @param Replace Replacement text.
##
function str_replace([string]$Str, [string]$Search, [string]$Replace) {
    if (-not $Search) { return $Str }
    $Str.Replace($Search, $Replace)
}

##
# @brief Count occurrences without overlap. An empty substring counts as 0.
# @param Str String to search.
# @param Sub Substring to count.
##
function str_count([string]$Str, [string]$Sub) {
    if (-not $Sub) { return 0 }
    ($Str.Length - $Str.Replace($Sub, '').Length) / $Sub.Length
}

##
# @brief Print part of a string. A negative start counts from the end.
# @param Str String to slice.
# @param Start Index to start at.
# @param Length Optional length, default the rest.
##
function str_slice([string]$Str, [int]$Start, $Length) {
    if ($Start -lt 0) { $Start += $Str.Length; if ($Start -lt 0) { return '' } }
    $Start = [Math]::Min($Start, $Str.Length)
    $max = $Str.Length - $Start
    if ($null -eq $Length) { $Length = $max }
    $Str.Substring($Start, [Math]::Max(0, [Math]::Min([int]$Length, $max)))
}

##
# @brief Print a string repeated.
# @param Str String to repeat.
# @param Count Number of repetitions.
##
function str_repeat([string]$Str, [int]$Count) { $Str * [Math]::Max(0, $Count) }

##
# @brief Join items with a separator.
# @param args Separator, then the items.
##
function str_join {
    $sep, $items = $args
    @($items) -join $sep
}

##
# @brief Output one item per field. An empty separator keeps the string whole.
# @param Str String to split.
# @param Sep Separator.
##
function str_split([string]$Str, [string]$Sep) {
    if (-not $Sep) { return $Str }
    $Str.Split([string[]]@($Sep), [StringSplitOptions]::None)
}

##
# @brief Pad on the left to a minimum width.
# @param Str String to pad.
# @param Width Minimum width.
# @param Char Padding character, default space.
##
function str_pad_left([string]$Str, [int]$Width, [char]$Char = ' ')  { $Str.PadLeft($Width, $Char) }

##
# @brief Pad on the right to a minimum width.
# @param Str String to pad.
# @param Width Minimum width.
# @param Char Padding character, default space.
##
function str_pad_right([string]$Str, [int]$Width, [char]$Char = ' ') { $Str.PadRight($Width, $Char) }

##
# @brief Print a string reversed.
# @param Str String to reverse.
##
function str_reverse([string]$Str) {
    $chars = $Str.ToCharArray()
    [array]::Reverse($chars)
    -join $chars
}

##
# @brief Print a string with its first character in upper case.
# @param Str String to convert.
##
function str_capitalize([string]$Str) {
    if (-not $Str) { return '' }
    $Str.Substring(0, 1).ToUpper() + $Str.Substring(1)
}

##
# @brief Print the match of a .NET regex, or nothing.
# @param Str String to search.
# @param Regex Regular expression.
# @param Group Capture group, default 0.
##
function str_match([string]$Str, [string]$Regex, [int]$Group = 0) {
    $m = [regex]::Match($Str, $Regex)
    if ($m.Success) { $m.Groups[$Group].Value }
}
