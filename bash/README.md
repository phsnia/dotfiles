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

### `is_file()`

Check whether a path is a regular file.

- `path`: Path to check.
- Returns: 0 if it is a file, 1 otherwise.

### `is_dir()`

Check whether a path is a directory.

- `path`: Path to check.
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

Each test runs in its own subshell. A failed assert aborts its test; otherwise
a test passes when it returns 0.
- Returns: 0 when all tests pass, 1 otherwise.

## json.sh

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
