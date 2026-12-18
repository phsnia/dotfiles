## cli.ts

### `import`

Simple CLI framework.

> Note: Parses the first positional as a subcommand and passes the rest to it.

### `export function color(text: string, value: string): string`

Wrap text in an ANSI color when stdout is a terminal.

- `text`: Text to wrap.
- `value`: ANSI escape code to apply.
- Returns: Colored text, or the plain text when not a TTY.

### `export function error(message: string): void`

Print an error message to stderr.

- `message`: Message to print.

### `export class CLI`

Minimal subcommand-based CLI.


### `constructor(`

Build the CLI.

- `name`: Program name shown in usage.
- `description`: Program description shown in help.
- `version`: Version printed by ``-v``.

### `command(name: string, description: string, handler: Handler): void`

Register a subcommand.

- `name`: Subcommand name.
- `description`: Subcommand description shown in help.
- `handler`: Command handler.

### `run(argv = Bun.argv.slice(2)): number`

Parse arguments and dispatch the selected command.

- Returns: Process exit status.

### `help(): void`

Print usage for the CLI and its commands.


### `export function requireFile(path: string): string`

Ensure a path is an existing file.

- `path`: Path to check.
- Returns: The path when valid.
- Raises `FileNotFoundError`: If the path is not a file.

### `export function requireDirectory(path: string): string`

Ensure a path is an existing directory.

- `path`: Path to check.
- Returns: The path when valid.
- Raises `NotADirectoryError`: If the path is not a directory.

## docgen.ts

### `import`

Minimal source documentation generator.

> Note: Reads Python via a parser and other languages via tagged comments,
then writes Markdown. With no paths, ``render`` documents this file.

### `function stripLine(line: string): string | null`

Strip a line-comment prefix from a line.

- `line`: Source line.
- Returns: Comment text, or null when the line is not a comment.

### `function* blocks(text: string): Generator<[string, string[]]>`

Yield ``(declaration, doc lines)`` for tagged comment blocks.

Supports ``//``, ``#``, ``--``, ``;``, ``%`` line comments and slash-star
or ``<!-- -->`` block comments. Only blocks containing a Doxygen tag are
yielded.
- `text`: Source text.
- Returns: Iterator of ``(declaration, lines)`` pairs.

### `function commentDocs(path: string): string`

Render Markdown API docs from tagged comments in any language.

- `path`: Source file.
- Returns: Markdown document.

### `function docstring(node: Node, src: string): string`

type Node = ReturnType<typeof parser.parse>["topNode"];
Return a node's docstring.

- `node`: Module, function or class node.
- Returns: Stripped docstring, or an empty string.

### `function formatDoc(text: string): string[]`

Turn docstring tags into Markdown lines.

- `text`: Raw docstring.
- Returns: Markdown lines.

### `function* functions(parent: Node): Generator<Node>`

Yield direct child functions, unwrapping decorators.

- `parent`: Statements parent node.
- Returns: Iterator of function nodes.

### `function functionDocs(node: Node, level: number, src: string): string[]`

Render a function or method as a heading plus its docstring.

- `node`: Function or method node.
- `level`: Markdown heading level.
- Returns: Markdown lines.

### `function classDocs(node: Node, src: string): string[]`

Render a class and its methods.

- `node`: Class node.
- Returns: Markdown lines.

### `function pythonDocs(path: string): string`

Render Markdown API docs for a Python file.

- `path`: Python source file.
- Returns: Markdown document.

### `function render(path: string): string`

Render one source file as Markdown.

- `path`: Source file.
- Returns: Markdown document.

### `function renderCommand(...paths: string[]): void`

Document the given paths, or this file when none are given.

- `paths`: Files to document.

### `function* sources(root: string): Generator<string>`

Yield source files under a root directory.

> Note: Hidden paths and ``__pycache__`` are skipped.
- `root`: Directory to scan.
- Returns: Iterator of source paths.

### `function generateCommand(inputDir: string, outputFile: string): void`

Document every source file under a folder into one file.

> Note: A relative output path is written inside ``input_dir``.
- `inputDir`: Folder to scan.
- `outputFile`: Markdown file to write.

### `function main(): number`

Run the CLI.

- Returns: Process exit status.

## script.sh
