#!/usr/bin/env python3
"""@brief Minimal source documentation generator.

@note Reads Python via AST and other languages via tagged comments, then writes
Markdown. With no paths, ``render`` documents this file.
"""
import argparse
import ast
from enum import StrEnum
from pathlib import Path

from cli import CLI, require_directory, require_file

app = CLI("docgen", "Minimal source documentation generator")


class Tag(StrEnum):
    """@brief Doxygen-style tag prefixes understood in docstrings."""

    BRIEF = "@brief"
    PARAM = "@param"
    RETURN = "@return"
    RAISE = "@raise"
    NOTE = "@note"


LINE_PREFIXES = ("///", "//!", "//", "--", "#", ";", "%")
TRIM_CHARS = "#*/-!;% \t"
PROLOGUE = ("set ", "export ", "source ")


def _strip_line(line: str):
    """@brief Strip a line-comment prefix from a line.

    @param line Source line.
    @return Comment text, or None when the line is not a comment.
    """
    text = line.strip()
    for prefix in LINE_PREFIXES:
        if text.startswith(prefix):
            return text[len(prefix):].strip()
    return None


def _blocks(text: str):
    """@brief Yield ``(declaration, doc lines)`` for tagged comment blocks.

    Supports ``//``, ``#``, ``--``, ``;``, ``%`` line comments and ``/* */``
    or ``<!-- -->`` block comments. Only blocks containing a Doxygen tag are
    yielded.

    @param text Source text.
    @return Iterator of ``(declaration, lines)`` pairs.
    """
    lines = text.splitlines()
    tags = tuple(Tag)
    seen_code = False
    i = 0
    while i < len(lines):
        stripped = lines[i].strip()
        block = None
        if stripped.startswith("/*"):
            i += 1
            block = []
            while i < len(lines) and "*/" not in lines[i]:
                block.append(lines[i].strip().lstrip("*").strip())
                i += 1
            i += 1
        elif stripped.startswith("<!--"):
            i += 1
            block = []
            while i < len(lines) and "-->" not in lines[i]:
                block.append(lines[i].strip())
                i += 1
            i += 1
        else:
            content = _strip_line(lines[i])
            if content is None:
                if stripped:
                    seen_code = True
                i += 1
                continue
            block = []
            while i < len(lines):
                content = _strip_line(lines[i])
                if content is None:
                    break
                block.append(content)
                i += 1
        block = [line for line in block if line.strip(TRIM_CHARS)]
        if block and any(line.startswith(tags) for line in block):
            while i < len(lines) and (not lines[i].strip() or _strip_line(lines[i]) is not None):
                i += 1
            code = lines[i].strip().split("{")[0].strip().rstrip(":") if i < len(lines) else ""
            if not seen_code and code.startswith(PROLOGUE):
                code = ""
            yield code, block


def comment_docs(path: Path) -> str:
    """@brief Render Markdown API docs from tagged comments in any language.

    @param path Source file.
    @return Markdown document.
    """
    out = [f"## {path.name}", ""]
    for code, block in _blocks(path.read_text(encoding="utf-8")):
        if code:
            out += [f"### `{code}`", ""]
        out += _format_doc("\n".join(block)) + [""]
    return "\n".join(out).rstrip() + "\n"


def _docstring(node) -> str:
    """@brief Return a node's docstring.

    @param node AST node.
    @return Stripped docstring, or an empty string.
    """
    return (ast.get_docstring(node) or "").strip()


def _format_doc(text: str) -> list[str]:
    """@brief Turn docstring tags into Markdown lines.

    @param text Raw docstring.
    @return Markdown lines.
    """
    out = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            continue
        tag, _, desc = line.partition(" ")
        if tag == Tag.BRIEF:
            out += [desc, ""]
        elif tag == Tag.PARAM:
            name, _, value = desc.partition(" ")
            out.append(f"- `{name}`: {value}".rstrip(" :"))
        elif tag == Tag.RETURN:
            out.append(f"- Returns: {desc}")
        elif tag == Tag.RAISE:
            exc, _, value = desc.partition(" ")
            out.append(f"- Raises `{exc}`: {value}")
        elif tag == Tag.NOTE:
            out.append(f"> Note: {desc}")
        else:
            out.append(line)
    return out


def _function(node, level: int) -> list[str]:
    """@brief Render a function or method as a heading plus its docstring.

    @param node Function or method AST node.
    @param level Markdown heading level.
    @return Markdown lines.
    """
    lines = [f"{'#' * level} `{node.name}({ast.unparse(node.args)})`", ""]
    if doc := _docstring(node):
        lines += _format_doc(doc) + [""]
    return lines


def _class(node) -> list[str]:
    """@brief Render a class and its methods.

    @param node Class AST node.
    @return Markdown lines.
    """
    lines = [f"### `{node.name}`", ""]
    if doc := _docstring(node):
        lines += _format_doc(doc) + [""]
    for child in node.body:
        if isinstance(child, (ast.FunctionDef, ast.AsyncFunctionDef)):
            lines += _function(child, 4)
    return lines


def python_docs(path: Path) -> str:
    """@brief Render Markdown API docs for a Python file.

    @param path Python source file.
    @return Markdown document.
    """
    tree = ast.parse(path.read_text(encoding="utf-8"))
    lines = [f"## {path.name}", ""]
    if doc := _docstring(tree):
        lines += _format_doc(doc) + [""]
    for node in tree.body:
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            lines += _function(node, 3)
        elif isinstance(node, ast.ClassDef):
            lines += _class(node)
    return "\n".join(lines).rstrip() + "\n"


def render(path: Path) -> str:
    """@brief Render one source file as Markdown.

    @param path Source file.
    @return Markdown document.
    """
    if path.suffix == ".py":
        return python_docs(path)
    return comment_docs(path)


def render_command(args: argparse.Namespace) -> None:
    """@brief Document the given paths, or this file when none are given.

    @param args Parsed CLI arguments.
    """
    paths = args.paths or [Path(__file__).resolve()]
    docs = []
    for path in paths:
        require_file(path)
        docs.append(render(path).rstrip("\n"))
    print("\n\n".join(docs))


SKIP_DIRS = {"__pycache__"}
CODE_SUFFIXES = {
    ".py", ".pyw", ".sh", ".bash", ".zsh", ".fish",
    ".js", ".mjs", ".cjs", ".jsx", ".ts", ".tsx",
    ".go", ".rs", ".c", ".h", ".cc", ".cpp", ".cxx", ".hpp", ".hh",
    ".java", ".kt", ".kts", ".scala", ".groovy", ".cs", ".fs", ".fsx",
    ".swift", ".dart", ".rb", ".php", ".lua", ".pl", ".pm", ".r", ".R",
    ".jl", ".sql", ".vim", ".el", ".clj", ".cljs", ".hs", ".ml", ".mli",
    ".zig", ".nim", ".ex", ".exs", ".erl", ".hrl", ".d", ".v",
    ".asm", ".s",
}


def _sources(root: Path):
    """@brief Yield source files under a root directory.

    @note Hidden paths and ``__pycache__`` are skipped.
    @param root Directory to scan.
    @return Iterator of source paths.
    """
    for path in sorted(root.rglob("*")):
        if not path.is_file() or path.suffix not in CODE_SUFFIXES:
            continue
        parts = path.relative_to(root).parts
        if any(part.startswith(".") or part in SKIP_DIRS for part in parts):
            continue
        yield path


def generate_command(args: argparse.Namespace) -> None:
    """@brief Document every source file under a folder into one file.

    @note A relative output path is written inside ``input_dir``.
    @param args Parsed CLI arguments.
    """
    require_directory(args.input_dir)
    docs = [render(path).rstrip("\n") for path in _sources(args.input_dir)]
    output = args.output_file
    if not output.is_absolute():
        output = args.input_dir / output
    output.write_text("\n\n".join(docs) + "\n", encoding="utf-8")


render_parser = app.command("render", "Render source files as Markdown")(render_command)
render_parser.add_argument("paths", nargs="*", type=Path, help="files to document")

generate_parser = app.command(
    "generate", "Document every source file in a folder"
)(generate_command)
generate_parser.add_argument("input_dir", type=Path, help="folder to scan")
generate_parser.add_argument("output_file", type=Path, help="Markdown file to write, relative to the input folder")


def main() -> int:
    """@brief Run the CLI.

    @return Process exit status.
    """
    return app.run()


if __name__ == "__main__":
    raise SystemExit(main())
