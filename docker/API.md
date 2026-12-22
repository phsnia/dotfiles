## d4r.sh

### `template()`

Create a folder with a compose.yml and .env.example template.

- `name`: Folder name to create in the current directory.

### `stack_up()`

Start the stack from compose.yml: databases first, then the rest.

Services whose container already exists (any state or project) are skipped.
- `service...`: Optional services to start (default: all).

### `stack_down()`

Stop and remove the stack's containers (volumes are kept).

- `service...`: Optional services to stop (default: all).
