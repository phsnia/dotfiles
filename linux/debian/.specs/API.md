## dot.sh

### `section_list()`

Print the entries of one [section] of an INI-style file, without comments.

- `file`: File to read (a missing file prints nothing).
- `section`: Section name.

### `lock_get()`

Print the locked version of a package, or nothing when it is not locked.

- `section`: Section name.
- `pkg`: Package name.

### `lock_write()`

Rewrite the lock file with the installed version of every package listed in packages.conf.


### `section_usable()`

Check that the tool behind a section is available, warning when it is not.

- `section`: Section name.

### `prune_section()`

Uninstall packages recorded in the lock but no longer listed in packages.conf.

- `section`: Section name.

### `install_section()`

Install the listed packages of a section that are missing.

With pin, missing packages are installed at their locked version, and every
listed package is compared with the lock: a difference only warns.
- `section`: Section name.
- `pin`: 1 to follow the lock, 0 to install the latest.

### `upgrade_section()`

Upgrade the listed packages of a section that are installed.

- `section`: Section name.

### `sync()`

Install missing packages and prune removed ones, following the lock or not.

- `pin`: 1 to follow packages.lock, 0 to install the latest.

### `install()`

Install what packages.lock says (versions that differ only warn); the lock is not changed.


### `update()`

Install missing packages, prune removed ones, upgrade everything, then rewrite the lock.
