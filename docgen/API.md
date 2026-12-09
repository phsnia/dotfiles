## cli.py

Simple CLI framework built on argparse.


### `Color`

ANSI escape codes for terminal output.


### `color(text: str, value: str)`

Wrap text in an ANSI color when stdout is a terminal.

- `text`: Text to wrap.
- `value`: ANSI escape code to apply.
- Returns: Colored text, or the plain text when not a TTY.

### `info(message: str)`

Print an informational message to stdout.

- `message`: Message to print.

### `success(message: str)`

Print a success message to stdout.

- `message`: Message to print.

### `warning(message: str)`

Print a warning message to stderr.

- `message`: Message to print.

### `error(message: str)`

Print an error message to stderr.

- `message`: Message to print.

### `debug(message: str)`

Print a dimmed debug message to stdout.

- `message`: Message to print.

### `CLI`

Minimal subcommand-based CLI wrapper around argparse.


#### `__init__(self, name: str, description: str='', version: str=VERSION)`

Build the root parser.

- `name`: Program name shown in usage.
- `description`: Program description shown in help.
- `version`: Version printed by ``-v``.

#### `add_argument(self, *args, **kwargs)`

Add an argument to the root parser.

- `args`: Positional arguments forwarded to ``add_argument``.
- `kwargs`: Keyword arguments forwarded to ``add_argument``.

#### `command(self, name: str, description: str='')`

Register a subcommand, returning its parser.

- `name`: Subcommand name.
- `description`: Subcommand description shown in help.
- Returns: Decorator that binds a handler and returns its parser.

#### `run(self)`

Parse arguments and dispatch the selected command.

- Returns: Process exit status.

### `require_file(path: Path)`

Ensure a path is an existing file.

- `path`: Path to check.
- Returns: The path when valid.
- Raises `FileNotFoundError`: If the path is not a file.

### `require_directory(path: Path)`

Ensure a path is an existing directory.

- `path`: Path to check.
- Returns: The path when valid.
- Raises `NotADirectoryError`: If the path is not a directory.

## docgen.py

Minimal source documentation generator.

> Note: Reads Python via AST and other languages via tagged comments, then writes
Markdown. With no paths, ``render`` documents this file.

### `Tag`

Doxygen-style tag prefixes understood in docstrings.


### `_strip_line(line: str)`

Strip a line-comment prefix from a line.

- `line`: Source line.
- Returns: Comment text, or None when the line is not a comment.

### `_blocks(text: str)`

Yield ``(declaration, doc lines)`` for tagged comment blocks.

Supports ``//``, ``#``, ``--``, ``;``, ``%`` line comments and ``/* */``
or ``<!-- -->`` block comments. Only blocks containing a Doxygen tag are
yielded.
- `text`: Source text.
- Returns: Iterator of ``(declaration, lines)`` pairs.

### `comment_docs(path: Path)`

Render Markdown API docs from tagged comments in any language.

- `path`: Source file.
- Returns: Markdown document.

### `_docstring(node)`

Return a node's docstring.

- `node`: AST node.
- Returns: Stripped docstring, or an empty string.

### `_format_doc(text: str)`

Turn docstring tags into Markdown lines.

- `text`: Raw docstring.
- Returns: Markdown lines.

### `_function(node, level: int)`

Render a function or method as a heading plus its docstring.

- `node`: Function or method AST node.
- `level`: Markdown heading level.
- Returns: Markdown lines.

### `_class(node)`

Render a class and its methods.

- `node`: Class AST node.
- Returns: Markdown lines.

### `python_docs(path: Path)`

Render Markdown API docs for a Python file.

- `path`: Python source file.
- Returns: Markdown document.

### `render(path: Path)`

Render one source file as Markdown.

- `path`: Source file.
- Returns: Markdown document.

### `render_command(args: argparse.Namespace)`

Document the given paths, or this file when none are given.

- `args`: Parsed CLI arguments.

### `_sources(root: Path)`

Yield source files under a root directory.

> Note: Hidden paths and ``__pycache__`` are skipped.
- `root`: Directory to scan.
- Returns: Iterator of source paths.

### `generate_command(args: argparse.Namespace)`

Document every source file under a folder into one file.

> Note: A relative output path is written inside ``input_dir``.
- `args`: Parsed CLI arguments.

### `main()`

Run the CLI.

- Returns: Process exit status.
