---
name: docgen
description: Generate or update Markdown API docs (API.md) from source files with the docgen CLI, and write the tagged doc comments it reads. Use when the user asks to document code, regenerate API.md, or says "docgen".
allowed-tools: Bash(docgen:*)
---

# docgen

`docgen` turns tagged doc comments in source files into Markdown. It reads Python via a parser and any other language via comment blocks.

## Commands

```
docgen generate <files-or-folders...>   # document sources as Markdown (stdout)
docgen render <file>                    # render one source file as Markdown
```

Output goes to stdout. Write to a temp file, then move it, so a failure never leaves a half-written file:

```
docgen generate src/*.sh > API.md.tmp && mv API.md.tmp API.md
```

If `docgen` is missing, build it from `docgen/` with `./script.sh`.

## Comment format

Put a block directly above the declaration. Supported tags: `@brief`, `@param`, `@return`, `@raise`, `@note`. Any comment prefix works (`#`, `//`, `///`, `--`, `;`, `%`, `*`).

```bash
##
# @brief Print the length of a string.
#
# @param str String to measure.
# @return Length in characters.
##
str_length() { ... }
```

```ts
/**
 * @brief Strip a line-comment prefix.
 * @param line Source line.
 * @return Comment text, or null.
 */
```

Python uses ordinary docstrings.

## Workflow

1. Add or fix tagged comments on the public functions that changed.
2. Run `docgen generate` on the relevant files or folders and write the result to `API.md`.
3. Skim the output. A function with no entry has a missing or malformed comment block.
4. Report which files were regenerated.

Keep comments short: one `@brief` line, one `@param` per argument.
