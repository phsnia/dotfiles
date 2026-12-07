# git

XDG-based git configuration. Symlinked to `~/.config/git` by
`linux/arch/bootstrap.sh`.

Git reads `$XDG_CONFIG_HOME/git/config` — no `~/.gitconfig` needed.

Personal data and secrets are gitignored and only exist on the machine.

## Files

| File            | Tracked | Purpose                                     |
| --------------- | ------- | ------------------------------------------- |
| `config`        | yes     | defaults, credential helper, include `local`|
| `local.example` | yes     | template for `local`                        |
| `.env.example`  | yes     | template for `.env`                         |
| `local`         | **no**  | `[user]` identity                           |
| `.env`          | **no**  | credentials for `store` helper              |

## Setup

### Identity

```bash
cp ~/.config/git/local.example ~/.config/git/local
$EDITOR ~/.config/git/local
chmod 600 ~/.config/git/local
```

### Credentials

```bash
cp ~/.config/git/.env.example ~/.config/git/.env
$EDITOR ~/.config/git/.env          # paste real token
chmod 600 ~/.config/git/.env
```

Or let git write it (keeps the token out of shell history):

```bash
printf 'protocol=https\nhost=github.com\nusername=<user>\npassword=<token>\n\n' \
    | git credential approve
```

## How it works

`config` includes the identity file and points `store` at `.env`:

```ini
[include]
    path = local

[credential]
    helper = store --file=$HOME/.config/git/.env
```

`$HOME` (not `~`) is required — git expands `$HOME` through the shell,
but `~` in the middle of a word does not expand.

The helper is unscoped: `store` only answers for hosts with a line in
the file, so credentials are never offered to the wrong host.

## Verify

```bash
git config user.email
git config --show-origin user.email
printf 'protocol=https\nhost=github.com\n\n' | git credential fill
```

## Rotate

Edit the token in `.env` — nothing caches it:

```bash
$EDITOR ~/.config/git/.env
```

Revoke the old token in GitHub → Settings → Developer settings →
Personal access tokens.

## Caveats

- `.env` is plaintext (`chmod 600` is the only protection).
- For keyring-backed credentials, use `git config credential.helper libsecret`.
- If `~/.gitconfig` exists it overrides this config — delete it.
