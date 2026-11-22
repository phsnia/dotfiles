---
title: setup.md

---

# setup.md






## Source code

```markdown
# Doxygen Setup

Table of contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Installation](#installation)
   - [3.1 Package managers](#package-managers)
   - [3.2 Portable install (no root)](#portable-install)
   - [3.3 Verify](#verify)
4. [Repository layout](#layout)
5. [Configure the Doxyfile](#configure)
   - [5.1 Core settings](#core-settings)
   - [5.2 Setting reference](#setting-reference)
   - [5.3 Markdown main page](#markdown-main-page)
6. [Document the code](#document-code)
   - [6.1 Comment blocks](#comment-blocks)
   - [6.2 Common commands](#common-commands)
   - [6.3 File-level docs](#file-level-docs)
   - [6.4 Shell scripts](#shell-scripts)
7. [Generate the reference](#generate)
   - [7.1 Local build](#local-build)
   - [7.2 Helper script](#helper-script)
   - [7.3 Update the config](#update-config)
   - [7.4 Markdown output](#markdown-output)
8. [Publish the output](#publish)
9. [Continuous integration](#ci)
10. [Troubleshooting](#troubleshooting)

## 1. Overview {#overview}

Doxygen reads source code and Markdown files and produces a static HTML
reference. In this repository:

- `doxygen/` holds the source documentation and the `Doxyfile`.
- `docs/` holds the generated references: `docs/html/` (site) and `docs/md/`
  (Markdown, via Doxybook2).

The repository has no C/C++ sources, so the Markdown pages themselves are the
input (`USE_MDFILE_AS_MAINPAGE`). When C/C++ is added later, point `INPUT` at it
and document functions with Doxygen comment blocks.

Example page: \ref demo.sh "demo.sh" documents a shell script from its source
comments.

## 2. Prerequisites {#prerequisites}

- Doxygen 1.10 or newer. This page was generated with 1.12.0.
- Optional: Graphviz (`dot`) for class, include, and caller graphs.
- Optional: a C/C++ compiler for Doxygen's preprocessing step
  (`ENABLE_PREPROCESSING`) if the code uses macros.

Doxygen does not need a build system or compiler to render Markdown pages.

## 3. Installation {#installation}

### 3.1 Package managers {#package-managers}

```sh
# Arch Linux
sudo pacman -S doxygen graphviz

# Debian / Ubuntu
sudo apt install doxygen graphviz

# Fedora
sudo dnf install doxygen graphviz

# macOS (Homebrew)
brew install doxygen graphviz

# Windows (winget)
winget install Doxygen.Doxygen
```

Graphviz is optional; install it only if `HAVE_DOT = YES`.

### 3.2 Portable install (no root) {#portable-install}

Official releases ship a standalone Linux archive. Extract it anywhere and add
its `bin` directory to `PATH`:

```sh
version=1.12.0
curl -fsSLO "https://github.com/doxygen/doxygen/releases/download/Release_${version//./_}/doxygen-${version}.linux.bin.tar.gz"
tar xzf "doxygen-${version}.linux.bin.tar.gz"
export PATH="$PWD/doxygen-${version}/bin:$PATH"
```

This is useful on machines without `sudo`, such as shared or container hosts.

### 3.3 Verify {#verify}

```sh
doxygen --version
dot -V          # only when Graphviz is installed
```

A version number must be printed. If `doxygen` is not found, the `PATH` change
above did not persist; add it to the shell profile.

## 4. Repository layout {#layout}

```text
dotfiles/
├── doxygen/
│   ├── Doxyfile       # configuration
│   ├── gen.sh         # HTML build helper
│   ├── gen-md.sh      # Markdown build helper
│   ├── sh2doxy.py     # shell-comment input filter
│   ├── fix-md-links.py# TOC link fixer for Doxybook2
│   ├── setup.md       # this page (main page)
│   └── demo.sh        # documented shell script
└── docs/
    ├── html/          # generated HTML reference
    ├── xml/           # generated Doxygen XML
    └── md/            # generated Markdown reference
```

`docs/` also contains hand-written notes such as `thunar-terminal.md`; the
generated sites live in the separate subdirectories.

## 5. Configure the Doxyfile {#configure}

Generate a commented default file with:

```sh
doxygen -g Doxyfile
```

Only a small subset of the ~300 settings needs changing. The file used here is:

```text
PROJECT_NAME           = "Doxygen Setup"
PROJECT_BRIEF          = "Reference for this repository"
OUTPUT_DIRECTORY       = ../docs
INPUT                  = .
FILE_PATTERNS          = *.md *.markdown *.c *.h *.cpp *.hpp *.sh
EXTENSION_MAPPING      = sh=C
FILTER_PATTERNS        = *.sh=./sh2doxy.py
EXCLUDE                = gen.sh gen-md.sh
RECURSIVE              = YES
USE_MDFILE_AS_MAINPAGE = setup.md
EXTRACT_ALL            = YES
QUIET                  = YES
WARN_IF_UNDOCUMENTED   = NO
WARN_IF_DOC_ERROR      = YES
GENERATE_HTML          = YES
HTML_OUTPUT            = html
GENERATE_XML           = YES
XML_OUTPUT             = xml
GENERATE_LATEX         = NO
SOURCE_BROWSER         = YES
HAVE_DOT               = NO
```

### 5.1 Core settings {#core-settings}

- `OUTPUT_DIRECTORY` is resolved relative to the directory Doxygen runs in, not
  relative to the `Doxyfile`. Run from `doxygen/` (the helper scripts do).
- `INPUT = .` scans the `doxygen/` directory only.
- `FILE_PATTERNS` limits input to Markdown, C/C++, and shell files.
- `EXTENSION_MAPPING` and `FILTER_PATTERNS` let the C parser read shell files
  (see §6.4).
- `USE_MDFILE_AS_MAINPAGE` makes `setup.md` the landing page.
- `GENERATE_XML` feeds the Markdown converter (see §7.4).
- `EXTRACT_ALL = YES` documents even symbols without comment blocks; set it to
  `NO` once the code is documented to surface missing docs as warnings.

### 5.2 Setting reference {#setting-reference}

| Setting | Purpose | Value here |
| --- | --- | --- |
| `PROJECT_NAME` | Title in the header and browser tab | `Doxygen Setup` |
| `OUTPUT_DIRECTORY` | Root output directory | `../docs` |
| `HTML_OUTPUT` | Subdirectory for HTML | `html` |
| `INPUT` | Files and directories to scan | `.` |
| `RECURSIVE` | Descend into subdirectories | `YES` |
| `USE_MDFILE_AS_MAINPAGE` | Markdown file used as index page | `setup.md` |
| `GENERATE_XML` | XML output for the Markdown converter | `YES` |
| `XML_OUTPUT` | Subdirectory for XML | `xml` |
| `FILTER_PATTERNS` | Rewrite shell docs before parsing | `*.sh=./sh2doxy.py` |
| `GENERATE_LATEX` | PDF output via LaTeX | `NO` |
| `SOURCE_BROWSER` | Cross-referenced source listing | `YES` |
| `HAVE_DOT` | Graphviz diagrams | `NO` |
| `WARN_IF_DOC_ERROR` | Report malformed comments | `YES` |
| `WARN_AS_ERROR` | Fail the build on warnings | `NO` |

Set `WARN_AS_ERROR = FAIL_ON_WARNINGS` in CI to keep documentation healthy.

### 5.3 Markdown main page {#markdown-main-page}

`USE_MDFILE_AS_MAINPAGE` only accepts a file that is also in `INPUT`. A Markdown
file may also declare itself with a `\mainpage` command, but the setting is
simpler when there is a single landing page.

Doxygen reads Markdown but does not write it. `GENERATE_MARKDOWN` is not a valid
setting; Doxygen reports `ignoring unsupported tag`. Generate HTML/XML directly,
or convert the XML to Markdown with Doxybook2 (see §7.4).

## 6. Document the code {#document-code}

### 6.1 Comment blocks {#comment-blocks}

Use `/** ... */` or `///` before the declaration. Doxygen associates the block
with the next symbol.

```c
/**
 * \brief Add two integers.
 *
 * \param a First operand.
 * \param b Second operand.
 * \return Sum of \p a and \p b.
 */
int add(int a, int b);
```

With `JAVADOC_AUTOBRIEF = YES` the first sentence becomes the brief description,
so `\brief` can be omitted. `@` may be used instead of `\` for every command.

### 6.2 Common commands {#common-commands}

| Command | Use |
| --- | --- |
| `\brief` | One-line summary |
| `\param name` | Document a parameter |
| `\return` | Document the return value |
| `\retval value` | Document a specific return value |
| `\note`, `\warning` | Callouts |
| `\see` | Cross reference |
| `\file` | Document the current file |
| `\ingroup` | Add to a named group |
| `\defgroup` | Define a group |
| `\code` / `\endcode` | Code block inside a comment |
| `\todo` | Track unfinished work |

### 6.3 File-level docs {#file-level-docs}

Each public header should start with a file block so it appears in the file
list:

```c
/** \file add.h
 *  \brief Integer arithmetic helpers.
 */
```

### 6.4 Shell scripts {#shell-scripts}

Doxygen has no Bash parser. Map the extension to C and give Doxygen comments it
understands. The bundled filter converts shell `##` blocks to C comments before
parsing:

```text
FILE_PATTERNS     = *.md *.sh
EXTENSION_MAPPING = sh=C
FILTER_PATTERNS   = *.sh=./sh2doxy.py
```

Write the documentation in the shell file:

```bash
##
# @brief Add two integers.
#
# @param a First integer.
# @param b Second integer.
#
# @return The sum of a and b.
##
sum() {
    local a=$1
    local b=$2
    echo $((a + b))
}
```

`sh2doxy.py` rewrites the block to `/** ... */` for Doxygen; the source listing
in the generated docs still shows the original `##` text.

Bash declares `sum()` without arguments, so Doxygen cannot match `@param` to a
parameter list and prints `has @param documentation sections but no arguments`.
The parameters still appear in the generated page; the warning is cosmetic.

See \ref demo.sh "demo.sh" for the complete example.

## 7. Generate the reference {#generate}

### 7.1 Local build {#local-build}

From the repository root:

```sh
cd doxygen
doxygen Doxyfile
```

Or without changing directory:

```sh
(cd doxygen && doxygen Doxyfile)
```

Open `docs/html/index.html` in a browser. A quick local server avoids
`file://` restrictions:

```sh
python3 -m http.server 8000 --directory docs/html
```

Then visit <http://localhost:8000>.

### 7.2 Helper script {#helper-script}

`doxygen/gen.sh` wraps the build so the working directory is always correct:

```sh
#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
rm -rf ../docs/html
doxygen Doxyfile
```

Run it from anywhere:

```sh
./doxygen/gen.sh
```

### 7.3 Update the config {#update-config}

After upgrading Doxygen, rewrite the file with new settings while keeping the
current values:

```sh
cd doxygen
doxygen -u Doxyfile
```

Without `-u`, `doxygen -g Doxyfile` overwrites the file with defaults; back it
up first.

### 7.4 Markdown output {#markdown-output}

Doxygen has no Markdown writer. It can write XML, which [Doxybook2][doxybook2]
converts to Markdown:

```sh
# One-time: download the Linux zip from the releases page and put the
# `doxygen` binary on PATH as `doxybook2`.
doxybook2 --version
```

Then build both formats:

```sh
./gen-md.sh
```

The script runs Doxygen, converts `docs/xml` to `docs/md`, and repairs the
table-of-contents links that Doxybook2 drops for section anchors.

```text
docs/md/
├── index.md           # main page
├── index_files.md     # file index
└── Files/
    ├── demo_8sh.md    # demo.sh reference
    └── setup_8md.md   # setup.md source listing
```

Two helpers support the conversion:

- `sh2doxy.py` — input filter that converts `##` blocks in shell files to the
  C comments Doxygen expects (§6.4).
- `fix-md-links.py` — restores `#section` links in the generated TOC.

[doxybook2]: https://github.com/matusnovak/doxybook2/releases

## 8. Publish the output {#publish}

The HTML is fully static. Common options:

- Commit `docs/html/` and serve it with GitHub Pages using `/docs` as the
  source folder.
- Build in CI and upload `docs/html/` as an artifact.
- Copy `docs/html/` to any web host.

If the generated site should not be tracked, add it to `.gitignore`:

```text
docs/html/
```

Do not edit files under `docs/html/` by hand; they are replaced on every build.

## 9. Continuous integration {#ci}

Minimal GitHub Actions job that fails on documentation warnings:

```yaml
name: docs
on: [push, pull_request]

jobs:
  doxygen:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: sudo apt-get update && sudo apt-get install -y doxygen
      - run: cd doxygen && doxygen Doxyfile
```

Add `WARN_AS_ERROR = FAIL_ON_WARNINGS` to the `Doxyfile` to enforce clean
builds. Upload `docs/html` with `actions/upload-artifact` when the output is
needed outside the job.

## 10. Troubleshooting {#troubleshooting}

| Symptom | Cause | Fix |
| --- | --- | --- |
| `warning: source '.' is not a readable file` | Doxygen ran outside `doxygen/` | Run from `doxygen/` or use `gen.sh` |
| Empty file list | `INPUT` or `FILE_PATTERNS` too narrow | Add the extension or directory |
| Markdown page missing | File not in `INPUT` | Add it to `INPUT` or `FILE_PATTERNS` |
| Main page is the default | `USE_MDFILE_AS_MAINPAGE` path wrong | Use the path as seen from the run directory |
| `warning: Problems running dot` | Graphviz missing | Install Graphviz or set `HAVE_DOT = NO` |
| Broken cross-references | Wrong anchor or symbol name | Check the warnings printed during the build |
| Old settings after upgrade | Config not regenerated | Run `doxygen -u Doxyfile` |

Warnings are printed to stderr and are not fatal unless `WARN_AS_ERROR` is set.
Read them after every build; each one points to a file and line.
```


-------------------------------

Updated on 2026-11-19 at 02:37:08 +0700
