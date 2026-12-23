## cli.ps1

### `function cli_init([string]$Name = 'cli', [string]$Version = '0.1.0', [string]$Description = '')`

Set the program details and reset the commands.

- `Name`: Program name.
- `Version`: Version string.
- `Description`: Text above the command list.

### `function cli_add([string]$Name, [string]$Description, $Handler)`

Register a subcommand.

- `Name`: Command name.
- `Description`: Text in the command list.
- `Handler`: Function to call.

### `function cli_usage`

Print the usage message and command list.


### `function cli_run`

Run a command. Throws when it is missing or unknown.

- `args`: Command name, then its arguments.

## core.ps1

### `function ok`

Print a green success line.

- `args`: Message to print.

### `function info`

Print a blue informational line.

- `args`: Message to print.

### `function warn`

Print a warning line to stderr.

- `args`: Message to print.

### `function err`

Print an error line to stderr.

- `args`: Message to print.

### `function die`

Throw with a message. It does not exit, so an interactive shell survives.

- `args`: Message to throw.

### `function trap_errors`

Make every error terminating for the whole session.


### `function has_cmd([string]$Name)`

Check whether a command exists.

- `Name`: Command name.
- Returns: True if found.

### `function require_cmd`

Throw unless every command exists.

- `args`: Command names.

### `function platform`

Print the platform: linux, macos, windows or unknown.


### `function is_linux`

Check whether the platform is Linux.

- Returns: True on Linux.

### `function is_macos`

Check whether the platform is macOS.

- Returns: True on macOS.

### `function is_windows`

Check whether the platform is Windows.

- Returns: True on Windows.

### `function is_wsl`

Check whether PowerShell runs inside WSL.

- Returns: True under WSL.

### `function require_platform`

Throw unless the platform is one of the given names.

- `args`: Allowed platform names.

### `function is_file([string]$Path)`

Check whether a path is a file.

- `Path`: Path to check.
- Returns: True if it is a file.

### `function is_dir([string]$Path)`

Check whether a path is a directory.

- `Path`: Path to check.
- Returns: True if it is a directory.

### `function exists([string]$Path)`

Check whether a path exists.

- `Path`: Path to check.
- Returns: True if it exists.

### `function is_link([string]$Path)`

Check whether a path is a symlink or junction, including a dangling one.

- `Path`: Path to check.
- Returns: True if it is a link.

### `function is_empty([string]$Path)`

Check whether a directory has no entries or a file has no bytes.

- `Path`: Path to check.
- Returns: True if empty, false if not or missing.

### `function ensure_dir([string]$Path)`

Create a directory and its missing parents.

- `Path`: Directory path.

### `function require_file`

Throw unless every path is a file.

- `args`: File paths.

### `function require_dir`

Throw unless every path is a directory.

- `args`: Directory paths.

## event.ps1

### `function event_on([string]$Name, $Callback)`

Register a function name or script block on an event.

- `Name`: Event name.
- `Callback`: Listener.
- Returns: False when either argument is empty.

### `function event_emit`

Call every listener in registration order.

- `args`: Event name, then listener arguments.

### `function event_has([string]$Name)`

Check whether an event has a listener.

- `Name`: Event name.
- Returns: True if it has one.

### `function event_clear([string]$Name)`

Remove every listener of an event.

- `Name`: Event name.

## example.ps1

## json.ps1

### `function _json_seek([string]$Json, [string]$Path)`

Find the value at a path. Throws when not found.

- `Json`: JSON text.
- `Path`: Dotted keys and indexes, e.g. a.b[0].c.
- Returns: Hashtable with a Value entry.

### `function _json_kind($Value)`

Name the JSON type of a parsed value.

- `Value`: Parsed value.

### `function json_get([string]$Json, [string]$Path)`

Print the value at a path: strings unquoted, anything else as compact JSON.

- `Json`: JSON text.
- `Path`: Path, empty for the whole document.

### `function json_type([string]$Json, [string]$Path)`

Print the type at a path: string, number, boolean, null, object or array.

- `Json`: JSON text.
- `Path`: Path, empty for the whole document.

## network.ps1

### `function http_get([string]$HostName = 'example.com', [string]$Path = '/', [int]$Port = 80)`

Print the raw HTTP/1.0 response of a GET request.

- `HostName`: Host name.
- `Path`: Request path.
- `Port`: TCP port.

## stow.ps1

### `function backup_path([string]$Dest)`

Map a destination to its backup path.

- `Dest`: Destination path.

### `function link_config([string]$Src, [string]$Dest)`

Link Src to Dest, moving any real path there to the backups first.

- `Src`: Source path.
- `Dest`: Link path.

### `function stow_dots([string]$Package = (Join-Path $PSScriptRoot '..\..\..\..\dots'))`

Link every entry of a package into the config folder.

- `Package`: Package folder, default the repo's dots.

## str.ps1

### `function str_length([string]$Str)`

Print the length of a string.

- `Str`: String to measure.

### `function str_upper([string]$Str)`

Print a string in upper case.

- `Str`: String to convert.

### `function str_lower([string]$Str)`

Print a string in lower case.

- `Str`: String to convert.

### `function str_trim([string]$Str)`

Print a string without leading and trailing whitespace.

- `Str`: String to trim.

### `function str_is_empty([string]$Str)`

Check whether a string is empty.

- `Str`: String to check.
- Returns: True if empty.

### `function str_starts_with([string]$Str, [string]$Prefix)`

Check whether a string starts with a prefix.

- `Str`: String to check.
- `Prefix`: Prefix to look for.
- Returns: True if it does.

### `function str_ends_with([string]$Str, [string]$Suffix)`

Check whether a string ends with a suffix.

- `Str`: String to check.
- `Suffix`: Suffix to look for.
- Returns: True if it does.

### `function str_contains([string]$Str, [string]$Sub)`

Check whether a string contains a substring.

- `Str`: String to search.
- `Sub`: Substring to look for.
- Returns: True if found.

### `function str_index([string]$Str, [string]$Sub)`

Print the first index of a substring, -1 when absent.

- `Str`: String to search.
- `Sub`: Substring to look for.

### `function str_last_index([string]$Str, [string]$Sub)`

Print the last index of a substring, -1 when absent.

- `Str`: String to search.
- `Sub`: Substring to look for.

### `function str_replace([string]$Str, [string]$Search, [string]$Replace)`

Replace every occurrence of a substring.

- `Str`: String to edit.
- `Search`: Substring to replace.
- `Replace`: Replacement text.

### `function str_count([string]$Str, [string]$Sub)`

Count occurrences without overlap. An empty substring counts as 0.

- `Str`: String to search.
- `Sub`: Substring to count.

### `function str_slice([string]$Str, [int]$Start, $Length)`

Print part of a string. A negative start counts from the end.

- `Str`: String to slice.
- `Start`: Index to start at.
- `Length`: Optional length, default the rest.

### `function str_repeat([string]$Str, [int]$Count)`

Print a string repeated.

- `Str`: String to repeat.
- `Count`: Number of repetitions.

### `function str_join`

Join items with a separator.

- `args`: Separator, then the items.

### `function str_split([string]$Str, [string]$Sep)`

Output one item per field. An empty separator keeps the string whole.

- `Str`: String to split.
- `Sep`: Separator.

### `function str_pad_left([string]$Str, [int]$Width, [char]$Char = ' ')`

Pad on the left to a minimum width.

- `Str`: String to pad.
- `Width`: Minimum width.
- `Char`: Padding character, default space.

### `function str_pad_right([string]$Str, [int]$Width, [char]$Char = ' ')`

Pad on the right to a minimum width.

- `Str`: String to pad.
- `Width`: Minimum width.
- `Char`: Padding character, default space.

### `function str_reverse([string]$Str)`

Print a string reversed.

- `Str`: String to reverse.

### `function str_capitalize([string]$Str)`

Print a string with its first character in upper case.

- `Str`: String to convert.

### `function str_match([string]$Str, [string]$Regex, [int]$Group = 0)`

Print the match of a .NET regex, or nothing.

- `Str`: String to search.
- `Regex`: Regular expression.
- `Group`: Capture group, default 0.

## time.ps1

### `function time_now`

Print the current Unix time in seconds.


### `function time_ms`

Print the current Unix time in milliseconds.


### `function time_timestamp`

Same as time_now.


### `function time_timestamp_ms`

Same as time_ms.


### `function time_format`

Format a Unix time. Supports %Y %m %d %H %M %S %s %%.

- `Format`: strftime format.
- `Epoch`: Unix seconds, default now.
- `Utc`: Use UTC instead of local time.

### `function time_date([string]$Format = '%Y-%m-%d')`

Format the current time.

- `Format`: strftime format, default %Y-%m-%d.

### `function time_since([long]$Start)`

Print the seconds elapsed since a Unix time.

- `Start`: Unix time in seconds.

### `function time_human([long]$Seconds)`

Print a duration as 1d 2h 3m 4s.

- `Seconds`: Non-negative whole seconds.

## unity.ps1

### `function assert_eq($Expected, $Actual)`

Fail the test unless two values are equal as strings.

- `Expected`: Expected value.
- `Actual`: Actual value.

### `function _unity_ok([scriptblock]$Command)`

Run a script block: success means no throw and not false.

- `Command`: Script block.

### `function assert_ok([scriptblock]$Command)`

Fail the test unless the script block succeeds.

- `Command`: Script block.

### `function assert_fail([scriptblock]$Command)`

Fail the test unless the script block fails.

- `Command`: Script block.

### `function unity_run`

Run every test_* function. Global state is shared between tests.

- Returns: True when all pass.

## scan.ps1

### `function scan_size`

Print the largest folders under a path.

- `path`: Folder to scan, default the current folder.
- `-t`: Folders to print per level.
- `-d`: Levels to print.
