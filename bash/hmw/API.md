## cli.sh

### `cli_init()`

Initialise the program name, version and description.

Resets any previously registered commands.
- `name`: Program name shown in usage.
- `version`: Version printed by `--version`.
- `description`: Text shown above the command list.

### `cli_add()`

Register a subcommand.

- `name`: Command name typed by the user.
- `description`: Text shown in the command list.
- `function`: Shell function to call for the command.

### `cli_usage()`

Print the usage message and command list.


### `cli_run()`

Dispatch the first argument to a registered command.

Handles `help`, `--help`, `-h`, `version`, `--version` and `-v` itself.
Remaining arguments are passed through unchanged.
- `...`: Command name followed by its arguments.
- Returns: 1 when no command is given or the command is unknown.

## core.sh

### `ok()`

Print a green success line.

- `msg`: Message to print.

### `err()`

Print a red error line to stderr.

- `msg`: Message to print.

### `warn()`

Print a yellow warning line to stderr.

- `msg`: Message to print.

### `info()`

Print a blue informational line.

- `msg`: Message to print.

### `die()`

Print an error line and exit with status 1.

- `msg`: Message to print.

### `trap_errors()`

Install an ERR trap that reports the failing line and exit code.

Callers should enable errexit inheritance (`set -E`) so the trap also fires
inside functions and subshells.

### `has_cmd()`

Check whether a command is available on PATH.

- `cmd`: Command name to look up.
- Returns: 0 if found, 1 otherwise.

### `require_cmd()`

Exit unless every command in the argument list is available on PATH.

- `...`: Command names to check.

### `platform()`

Print the current platform: linux, macos, windows, bsd or unknown.

Decided from $OSTYPE at call time. `windows` covers Git Bash, MSYS2 and
Cygwin; WSL reports `linux` (see is_wsl).

### `is_linux()`

Check whether the platform is Linux (WSL included).

- Returns: 0 on Linux, 1 otherwise.

### `is_macos()`

Check whether the platform is macOS.

- Returns: 0 on macOS, 1 otherwise.

### `is_windows()`

Check whether the platform is Windows (Git Bash, MSYS2 or Cygwin).

- Returns: 0 on Windows, 1 otherwise.

### `is_wsl()`

Check whether bash runs inside Windows Subsystem for Linux.

- Returns: 0 under WSL, 1 otherwise.

### `require_platform()`

Exit unless the current platform is one of the given names.

- `...`: Allowed platform names, as printed by `platform`.

### `is_file()`

Check whether a path is a regular file.

- `path`: Path to check.
- Returns: 0 if it is a file, 1 otherwise.

### `is_dir()`

Check whether a path is a directory.

- `$1`: The path string to check.
- Returns: 0 if it is a directory, 1 otherwise.

### `is_link()`

Check whether a path is a symbolic link.

- `path`: Path to check.
- Returns: 0 if it is a symlink, 1 otherwise.

### `exists()`

Check whether a path exists in any form.

- `path`: Path to check.
- Returns: 0 if it exists, 1 otherwise.

### `is_empty()`

Check whether a path is empty.

A directory is empty when it holds no entries. A file is empty when its size
is zero.
- `path`: Path to check.
- Returns: 0 if empty, 1 otherwise.

### `ensure_dir()`

Create a directory and its missing parents.

- `path`: Directory path to create.

### `require_file()`

Exit unless every argument is a regular file.

- `...`: File paths to check.

### `require_dir()`

Exit unless every argument is a directory.

- `...`: Directory paths to check.

## event.sh

### `event_on()`

Register a function to run when an event is emitted.

Registering the same function twice runs it twice.
- `event`: Event name.
- `callback`: Function to call; its name must not contain spaces.
- Returns: 1 when either argument is empty.

### `event_emit()`

Call every listener of an event, in registration order.

Does nothing when the event has no listeners.
- `event`: Event name.
- `...`: Arguments passed to each listener.
- Returns: The status of the last listener.

### `event_has()`

Check whether an event has any listener.

- `event`: Event name.
- Returns: 0 if it has a listener, 1 otherwise.

### `event_clear()`

Remove every listener of an event.

- `event`: Event name.

## example.sh

## json.sh

### `_json_eof()`

Check if a string is a directory path.


### `_json_adv()`

Check if a string is a directory path.


### `_json_ws()`

Check if a string is a directory path.


### `json_get()`

Extract a value from JSON by path.

The path is dotted keys and array indexes, e.g. `a.b[0].c`; empty means the
whole document. Prints a string unquoted and unescaped, and anything else
(number, boolean, null, object, array) as raw JSON text.
- `json`:  JSON text.
- `path`:  Path to the value.
- Returns: 0 on success, 1 when the path is not found or the JSON is malformed.
shortcut: keys containing '.', '[' or ']' cannot be addressed, \uXXXX is not
decoded and the input is not validated. Use jq past that.

### `json_type()`

Print the type of the value at a path.

Prints one of: string, number, boolean, null, object, array.
- `json`:  JSON text.
- `path`:  Path to the value; empty means the whole document.
- Returns: 0 on success, 1 when the path is not found or the value is invalid.

## network.sh

## stow.sh

Minimal stow for this repo's dots package.

The package is `dots/`: every top-level entry is linked into `~/.config/`.
Existing real paths are backed up under `~/.dotfiles-backups` instead of
being overwritten, so re-running is safe.
Used as a library by `linux/arch/bootstrap.sh` and runnable on its own.

### `backup_path()`

Map a destination path to where its backup is stored.

Paths under `$HOME` keep their relative layout; anything outside `$HOME`
falls back to the leaf name.
- `dest`: Destination path being backed up.
- Returns: Backup path under `STOW_BACKUP_DIR`.

### `link_config()`

Symlink `src` to `dest`.

An existing real path is removed only when it already matches the source;
otherwise it is backed up first.
- `src`: Source path to link from.
- `dest`: Destination link path.

### `stow_dots()`

Link every entry in the dots package into the target directory.

- Returns: 1 when the package directory is missing.

## str.sh

### `str_length()`

Print the length of a string.

- `str`: String to measure.

### `str_upper()`

Print a string in upper case.

- `str`: String to convert.

### `str_lower()`

Print a string in lower case.

- `str`: String to convert.

### `str_trim()`

Print a string without leading and trailing whitespace.

- `str`: String to trim.

### `str_is_empty()`

Check whether a string is empty.

- `str`: String to check.
- Returns: 0 if empty, 1 otherwise.

### `str_starts_with()`

Check whether a string starts with a prefix.

- `str`: String to check.
- `prefix`: Prefix to look for.
- Returns: 0 if it starts with the prefix, 1 otherwise.

### `str_ends_with()`

Check whether a string ends with a suffix.

- `str`: String to check.
- `suffix`: Suffix to look for.
- Returns: 0 if it ends with the suffix, 1 otherwise.

### `str_contains()`

Check whether a string contains a substring.

- `str`: String to search.
- `sub`: Substring to look for.
- Returns: 0 if found, 1 otherwise.

### `str_last_index()`

Print the index of the last occurrence of a substring.

Prints -1 when the substring is absent, and the string length when the
substring is empty.
- `str`: String to search.
- `sub`: Substring to look for.

### `str_replace()`

Print a string with every occurrence of a substring replaced.

An empty search leaves the string unchanged.
- `str`: String to edit.
- `search`: Substring to replace.
- `replace`: Replacement text.

### `str_index()`

Print the index of the first occurrence of a substring.

Prints -1 when the substring is absent, and 0 when the substring is empty.
- `str`: String to search.
- `sub`: Substring to look for.

### `str_count()`

Print how many times a substring occurs, without overlap.

An empty substring counts as 0.
- `str`: String to search.
- `sub`: Substring to count.

### `str_slice()`

Print part of a string.

A negative start counts from the end.
- `str`: String to slice.
- `start`: Index to start at.
- `length`: Optional number of characters; defaults to the rest.

### `str_repeat()`

Print a string repeated n times.

- `str`: String to repeat.
- `n`: Number of repetitions.

### `str_join()`

Print items joined by a separator.

- `sep`: Separator placed between items.
- `...`: Items to join.

### `str_split()`

Print the fields of a string, one per line.

An empty separator leaves the string as a single field. Read the result into
an array with `mapfile -t arr < <(str_split ...)`.
- `str`: String to split.
- `sep`: Separator between fields.

### `str_pad_left()`

Print a string padded on the left to a minimum width.

- `str`: String to pad.
- `width`: Minimum width.
- `char`: Optional single padding character; defaults to a space.
shortcut: a multi-character pad can overshoot the width.

### `str_pad_right()`

Print a string padded on the right to a minimum width.

- `str`: String to pad.
- `width`: Minimum width.
- `char`: Optional single padding character; defaults to a space.
shortcut: a multi-character pad can overshoot the width.

### `str_reverse()`

Print a string reversed.

- `str`: String to reverse.

### `str_capitalize()`

Print a string with its first character in upper case.

The rest of the string is left as is.
- `str`: String to convert.

### `str_match()`

Print the part of a string matching a regex.

Uses bash `=~`, so the regex is POSIX ERE. Prints the whole match, or capture
group n when given; an unset group prints an empty line.
- `str`: String to search.
- `regex`: Extended regular expression.
- `n`: Optional capture group; defaults to 0 (the whole match).
- Returns: 0 on a match, 1 otherwise (including an invalid regex).

## time.sh

### `time_now()`

Print the current Unix time in seconds.


### `time_ms()`

Print the current Unix time in milliseconds.


### `time_format()`

Print a Unix time using a strftime format.

- `format`: strftime format, e.g. `%Y-%m-%d %H:%M:%S`.
- `epoch`: Optional Unix time in seconds; defaults to now.
shortcut: the format must not contain ')'.

### `time_since()`

Print the seconds elapsed since a Unix time.

- `start`: Unix time in seconds, as printed by `time_now`.

### `time_human()`

Print a duration in seconds as `1d 2h 3m 4s`.

Zero units are omitted, and zero seconds prints `0s`.
- `seconds`: Non-negative whole number of seconds.
shortcut: negative or non-integer input is not handled.

## unity.sh

### `assert_eq()`

Fail the current test unless two strings are equal.

- `expected`: Expected value.
- `actual`: Actual value.

### `assert_ok()`

Fail the current test unless the command succeeds.

- `...`: Command and arguments to run.

### `assert_fail()`

Fail the current test unless the command fails.

- `...`: Command and arguments to run.

### `unity_run()`

Run every function named `test_*` and print a summary.

Each test runs in its own subshell, so state never leaks between tests.
A failed assert aborts its test; otherwise a test passes when it returns 0.
- Returns: 0 when all tests pass, 1 otherwise.

## core.sh

## event.sh

## json.sh

## str.sh

## time.sh

## cli.sh

### `cli_init()`

Initialise the program name, version and description.

Resets any previously registered commands.
- `name`: Program name shown in usage.
- `version`: Version printed by `--version`.
- `description`: Text shown above the command list.

### `cli_add()`

Register a subcommand.

- `name`: Command name typed by the user.
- `description`: Text shown in the command list.
- `function`: Shell function to call for the command.

### `cli_usage()`

Print the usage message and command list.


### `cli_run()`

Dispatch the first argument to a registered command.

Handles `help`, `--help`, `-h`, `version`, `--version` and `-v` itself.
Remaining arguments are passed through unchanged.
- `...`: Command name followed by its arguments.
- Returns: 1 when no command is given or the command is unknown.

## core.sh

### `ok()`

Print a green success line.

- `msg`: Message to print.

### `err()`

Print a red error line to stderr.

- `msg`: Message to print.

### `warn()`

Print a yellow warning line to stderr.

- `msg`: Message to print.

### `info()`

Print a blue informational line.

- `msg`: Message to print.

### `die()`

Print an error line and exit with status 1.

- `msg`: Message to print.

### `trap_errors()`

Install an ERR trap that reports the failing line and exit code.

Callers should enable errexit inheritance (`set -E`) so the trap also fires
inside functions and subshells.

### `has_cmd()`

Check whether a command is available on PATH.

- `cmd`: Command name to look up.
- Returns: 0 if found, 1 otherwise.

### `require_cmd()`

Exit unless every command in the argument list is available on PATH.

- `...`: Command names to check.

### `platform()`

Print the current platform: linux, macos, windows, bsd or unknown.

Decided from $OSTYPE at call time. `windows` covers Git Bash, MSYS2 and
Cygwin; WSL reports `linux` (see is_wsl).

### `is_linux()`

Check whether the platform is Linux (WSL included).

- Returns: 0 on Linux, 1 otherwise.

### `is_macos()`

Check whether the platform is macOS.

- Returns: 0 on macOS, 1 otherwise.

### `is_windows()`

Check whether the platform is Windows (Git Bash, MSYS2 or Cygwin).

- Returns: 0 on Windows, 1 otherwise.

### `is_wsl()`

Check whether bash runs inside Windows Subsystem for Linux.

- Returns: 0 under WSL, 1 otherwise.

### `require_platform()`

Exit unless the current platform is one of the given names.

- `...`: Allowed platform names, as printed by `platform`.

### `is_file()`

Check whether a path is a regular file.

- `path`: Path to check.
- Returns: 0 if it is a file, 1 otherwise.

### `is_dir()`

Check whether a path is a directory.

- `$1`: The path string to check.
- Returns: 0 if it is a directory, 1 otherwise.

### `is_link()`

Check whether a path is a symbolic link.

- `path`: Path to check.
- Returns: 0 if it is a symlink, 1 otherwise.

### `exists()`

Check whether a path exists in any form.

- `path`: Path to check.
- Returns: 0 if it exists, 1 otherwise.

### `is_empty()`

Check whether a path is empty.

A directory is empty when it holds no entries. A file is empty when its size
is zero.
- `path`: Path to check.
- Returns: 0 if empty, 1 otherwise.

### `ensure_dir()`

Create a directory and its missing parents.

- `path`: Directory path to create.

### `require_file()`

Exit unless every argument is a regular file.

- `...`: File paths to check.

### `require_dir()`

Exit unless every argument is a directory.

- `...`: Directory paths to check.

## event.sh

### `event_on()`

Register a function to run when an event is emitted.

Registering the same function twice runs it twice.
- `event`: Event name.
- `callback`: Function to call; its name must not contain spaces.
- Returns: 1 when either argument is empty.

### `event_emit()`

Call every listener of an event, in registration order.

Does nothing when the event has no listeners.
- `event`: Event name.
- `...`: Arguments passed to each listener.
- Returns: The status of the last listener.

### `event_has()`

Check whether an event has any listener.

- `event`: Event name.
- Returns: 0 if it has a listener, 1 otherwise.

### `event_clear()`

Remove every listener of an event.

- `event`: Event name.

## example.sh

## hmw_bash.sh

## json.sh

### `_json_eof()`

Check if a string is a directory path.


### `_json_adv()`

Check if a string is a directory path.


### `_json_ws()`

Check if a string is a directory path.


### `json_get()`

Extract a value from JSON by path.

The path is dotted keys and array indexes, e.g. `a.b[0].c`; empty means the
whole document. Prints a string unquoted and unescaped, and anything else
(number, boolean, null, object, array) as raw JSON text.
- `json`:  JSON text.
- `path`:  Path to the value.
- Returns: 0 on success, 1 when the path is not found or the JSON is malformed.
shortcut: keys containing '.', '[' or ']' cannot be addressed, \uXXXX is not
decoded and the input is not validated. Use jq past that.

### `json_type()`

Print the type of the value at a path.

Prints one of: string, number, boolean, null, object, array.
- `json`:  JSON text.
- `path`:  Path to the value; empty means the whole document.
- Returns: 0 on success, 1 when the path is not found or the value is invalid.

## network.sh

## stow.sh

Minimal stow for this repo's dots package.

The package is `dots/`: every top-level entry is linked into `~/.config/`.
Existing real paths are backed up under `~/.dotfiles-backups` instead of
being overwritten, so re-running is safe.
Used as a library by `linux/arch/bootstrap.sh` and runnable on its own.

### `backup_path()`

Map a destination path to where its backup is stored.

Paths under `$HOME` keep their relative layout; anything outside `$HOME`
falls back to the leaf name.
- `dest`: Destination path being backed up.
- Returns: Backup path under `STOW_BACKUP_DIR`.

### `link_config()`

Symlink `src` to `dest`.

An existing real path is removed only when it already matches the source;
otherwise it is backed up first.
- `src`: Source path to link from.
- `dest`: Destination link path.

### `stow_dots()`

Link every entry in the dots package into the target directory.

- Returns: 1 when the package directory is missing.

## str.sh

### `str_length()`

Print the length of a string.

- `str`: String to measure.

### `str_upper()`

Print a string in upper case.

- `str`: String to convert.

### `str_lower()`

Print a string in lower case.

- `str`: String to convert.

### `str_trim()`

Print a string without leading and trailing whitespace.

- `str`: String to trim.

### `str_is_empty()`

Check whether a string is empty.

- `str`: String to check.
- Returns: 0 if empty, 1 otherwise.

### `str_starts_with()`

Check whether a string starts with a prefix.

- `str`: String to check.
- `prefix`: Prefix to look for.
- Returns: 0 if it starts with the prefix, 1 otherwise.

### `str_ends_with()`

Check whether a string ends with a suffix.

- `str`: String to check.
- `suffix`: Suffix to look for.
- Returns: 0 if it ends with the suffix, 1 otherwise.

### `str_contains()`

Check whether a string contains a substring.

- `str`: String to search.
- `sub`: Substring to look for.
- Returns: 0 if found, 1 otherwise.

### `str_last_index()`

Print the index of the last occurrence of a substring.

Prints -1 when the substring is absent, and the string length when the
substring is empty.
- `str`: String to search.
- `sub`: Substring to look for.

### `str_replace()`

Print a string with every occurrence of a substring replaced.

An empty search leaves the string unchanged.
- `str`: String to edit.
- `search`: Substring to replace.
- `replace`: Replacement text.

### `str_index()`

Print the index of the first occurrence of a substring.

Prints -1 when the substring is absent, and 0 when the substring is empty.
- `str`: String to search.
- `sub`: Substring to look for.

### `str_count()`

Print how many times a substring occurs, without overlap.

An empty substring counts as 0.
- `str`: String to search.
- `sub`: Substring to count.

### `str_slice()`

Print part of a string.

A negative start counts from the end.
- `str`: String to slice.
- `start`: Index to start at.
- `length`: Optional number of characters; defaults to the rest.

### `str_repeat()`

Print a string repeated n times.

- `str`: String to repeat.
- `n`: Number of repetitions.

### `str_join()`

Print items joined by a separator.

- `sep`: Separator placed between items.
- `...`: Items to join.

### `str_split()`

Print the fields of a string, one per line.

An empty separator leaves the string as a single field. Read the result into
an array with `mapfile -t arr < <(str_split ...)`.
- `str`: String to split.
- `sep`: Separator between fields.

### `str_pad_left()`

Print a string padded on the left to a minimum width.

- `str`: String to pad.
- `width`: Minimum width.
- `char`: Optional single padding character; defaults to a space.
shortcut: a multi-character pad can overshoot the width.

### `str_pad_right()`

Print a string padded on the right to a minimum width.

- `str`: String to pad.
- `width`: Minimum width.
- `char`: Optional single padding character; defaults to a space.
shortcut: a multi-character pad can overshoot the width.

### `str_reverse()`

Print a string reversed.

- `str`: String to reverse.

### `str_capitalize()`

Print a string with its first character in upper case.

The rest of the string is left as is.
- `str`: String to convert.

### `str_match()`

Print the part of a string matching a regex.

Uses bash `=~`, so the regex is POSIX ERE. Prints the whole match, or capture
group n when given; an unset group prints an empty line.
- `str`: String to search.
- `regex`: Extended regular expression.
- `n`: Optional capture group; defaults to 0 (the whole match).
- Returns: 0 on a match, 1 otherwise (including an invalid regex).

## time.sh

### `time_now()`

Print the current Unix time in seconds.


### `time_ms()`

Print the current Unix time in milliseconds.


### `time_format()`

Print a Unix time using a strftime format.

- `format`: strftime format, e.g. `%Y-%m-%d %H:%M:%S`.
- `epoch`: Optional Unix time in seconds; defaults to now.
shortcut: the format must not contain ')'.

### `time_since()`

Print the seconds elapsed since a Unix time.

- `start`: Unix time in seconds, as printed by `time_now`.

### `time_human()`

Print a duration in seconds as `1d 2h 3m 4s`.

Zero units are omitted, and zero seconds prints `0s`.
- `seconds`: Non-negative whole number of seconds.
shortcut: negative or non-integer input is not handled.

## unity.sh

### `assert_eq()`

Fail the current test unless two strings are equal.

- `expected`: Expected value.
- `actual`: Actual value.

### `assert_ok()`

Fail the current test unless the command succeeds.

- `...`: Command and arguments to run.

### `assert_fail()`

Fail the current test unless the command fails.

- `...`: Command and arguments to run.

### `unity_run()`

Run every function named `test_*` and print a summary.

Each test runs in its own subshell, so state never leaks between tests.
A failed assert aborts its test; otherwise a test passes when it returns 0.
- Returns: 0 when all tests pass, 1 otherwise.

## script.sh

### `function_names()`

Print the names of the top-level functions defined in a file.


### `copy_clean()`

Copy one Kernel file to a folder with CR removed and top-level `declare -A` made global.

Args: <source file> <destination folder>

### `check_modules()`

Fail if a module sources a sibling that is not earlier in MODULES, or if two modules define the same function.


### `entry_file()`

Print the entry file that loads every module in MODULES.


### `smoke()`

Source the built folder in a clean shell and check every function is there and nothing leaks.
