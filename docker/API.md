## d4r.sh

### `template()`

Create a folder with a compose.yml and .env.example template.

- `name`: Folder name to create in the current directory.

### `template_1panel()`

Create a 1Panel local app package from templates/1panel.

Template files live in templates/1panel and use __NAME__ as the app-name
placeholder; the template's "version" folder is renamed to <version>.
- `name`: App key/folder name (lowercase letters, digits, '-', '_').
- `version`: App version folder (default: 1.0.0; no leading 'v').

### `stack_up()`

Start the stack from compose.yml: databases first, then the rest.

Services whose container already exists (any state or project) are skipped.
- `service...`: Optional services to start (default: all).

### `stack_down()`

Stop and remove the stack's containers (volumes are kept).

- `service...`: Optional services to stop (default: all).
