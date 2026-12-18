#!/usr/bin/env bun
/**
 * @brief Minimal source documentation generator.
 *
 * @note Reads Python via a parser and other languages via tagged comments,
 * then writes Markdown. With no paths, ``render`` documents this file.
 */
import { readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { basename, extname, join, relative, sep } from "node:path";
import { parser } from "@lezer/python";
import { CLI, requireDirectory, requireFile } from "./cli";

const app = new CLI("docgen", "Minimal source documentation generator");

const TAGS = ["@brief", "@param", "@return", "@raise", "@note"] as const;
const LINE_PREFIXES = ["///", "//!", "//", "--", "#", ";", "%"];
const TRIM_CHARS = /^[#*/\-!;% \t]+|[#*/\-!;% \t]+$/g;
const PROLOGUE = ["set ", "export ", "source "];

/**
 * @brief Strip a line-comment prefix from a line.
 *
 * @param line Source line.
 * @return Comment text, or null when the line is not a comment.
 */
function stripLine(line: string): string | null {
  const text = line.trim();
  for (const prefix of LINE_PREFIXES) {
    if (text.startsWith(prefix)) return text.slice(prefix.length).trim();
  }
  return null;
}

/**
 * @brief Yield ``(declaration, doc lines)`` for tagged comment blocks.
 *
 * Supports ``//``, ``#``, ``--``, ``;``, ``%`` line comments and slash-star
 * or ``<!-- -->`` block comments. Only blocks containing a Doxygen tag are
 * yielded.
 *
 * @param text Source text.
 * @return Iterator of ``(declaration, lines)`` pairs.
 */
function* blocks(text: string): Generator<[string, string[]]> {
  const lines = text.split("\n");
  let seenCode = false;
  let i = 0;
  while (i < lines.length) {
    const stripped = lines[i].trim();
    let block: string[];
    if (stripped.startsWith("/*")) {
      i += 1;
      block = [];
      while (i < lines.length && !lines[i].includes("*/")) {
        block.push(lines[i].trim().replace(/^\*+/, "").trim());
        i += 1;
      }
      i += 1;
    } else if (stripped.startsWith("<!--")) {
      i += 1;
      block = [];
      while (i < lines.length && !lines[i].includes("-->")) {
        block.push(lines[i].trim());
        i += 1;
      }
      i += 1;
    } else {
      if (stripLine(lines[i]) === null) {
        if (stripped) seenCode = true;
        i += 1;
        continue;
      }
      block = [];
      while (i < lines.length && stripLine(lines[i]) !== null) {
        block.push(stripLine(lines[i])!);
        i += 1;
      }
    }
    block = block.filter((line) => line.replace(TRIM_CHARS, "") !== "");
    if (block.length && block.some((line) => TAGS.some((tag) => line.startsWith(tag)))) {
      while (i < lines.length && (!lines[i].trim() || stripLine(lines[i]) !== null)) i += 1;
      let code = i < lines.length ? lines[i].trim().split("{")[0].trim().replace(/:+$/, "") : "";
      if (!seenCode && PROLOGUE.some((start) => code.startsWith(start))) code = "";
      yield [code, block];
    }
  }
}

/**
 * @brief Render Markdown API docs from tagged comments in any language.
 *
 * @param path Source file.
 * @return Markdown document.
 */
function commentDocs(path: string): string {
  const out = [`## ${basename(path)}`, ""];
  for (const [code, block] of blocks(readFileSync(path, "utf8"))) {
    if (code) out.push(`### \`${code}\``, "");
    out.push(...formatDoc(block.join("\n")), "");
  }
  return out.join("\n").trimEnd() + "\n";
}

/** @brief A Lezer Python syntax node. */
type Node = ReturnType<typeof parser.parse>["topNode"];

/**
 * @brief Return a node's docstring.
 *
 * @param node Module, function or class node.
 * @return Stripped docstring, or an empty string.
 */
function docstring(node: Node, src: string): string {
  const parent = node.name === "Script" ? node : node.getChild("Body");
  let statement = parent?.firstChild;
  if (statement?.name === ":") statement = statement.nextSibling;
  while (statement?.name === "Comment") statement = statement.nextSibling;
  const str = statement?.name === "ExpressionStatement" ? statement.firstChild : null;
  if (str?.name !== "String") return "";
  const text = src.slice(str.from, str.to);
  const quote = /^[rRbBuUfF]*("""|'''|"|')/.exec(text);
  if (!quote) return "";
  return text.slice(quote[0].length, text.length - quote[1].length).trim();
}

/**
 * @brief Turn docstring tags into Markdown lines.
 *
 * @param text Raw docstring.
 * @return Markdown lines.
 */
function formatDoc(text: string): string[] {
  const out: string[] = [];
  for (const raw of text.split("\n")) {
    const line = raw.trim();
    if (!line) continue;
    const split = line.indexOf(" ");
    const tag = (split < 0 ? line : line.slice(0, split)).replace(/:$/, "");
    const desc = split < 0 ? "" : line.slice(split + 1);
    const name = desc.indexOf(" ");
    if (tag === "@brief") out.push(desc, "");
    else if (tag === "@param") {
      out.push(`- \`${name < 0 ? desc : desc.slice(0, name)}\`: ${name < 0 ? "" : desc.slice(name + 1)}`.replace(/[ :]+$/, ""));
    } else if (tag === "@return") out.push(`- Returns: ${desc}`);
    else if (tag === "@raise") {
      out.push(`- Raises \`${name < 0 ? desc : desc.slice(0, name)}\`: ${name < 0 ? "" : desc.slice(name + 1)}`);
    } else if (tag === "@note") out.push(`> Note: ${desc}`);
    else out.push(line);
  }
  return out;
}

/**
 * @brief Yield direct child functions, unwrapping decorators.
 *
 * @param parent Statements parent node.
 * @return Iterator of function nodes.
 */
function* functions(parent: Node): Generator<Node> {
  for (let child = parent.firstChild; child; child = child.nextSibling) {
    if (child.name === "FunctionDefinition") yield child;
    else if (child.name === "DecoratedStatement") {
      const def = child.getChild("FunctionDefinition");
      if (def) yield def;
    }
  }
}

/**
 * @brief Render a function or method as a heading plus its docstring.
 *
 * @param node Function or method node.
 * @param level Markdown heading level.
 * @return Markdown lines.
 */
function functionDocs(node: Node, level: number, src: string): string[] {
  const text = (child: Node | null) => (child ? src.slice(child.from, child.to) : "");
  const params = node.getChild("ParamList");
  const args = params ? text(params).slice(1, -1).replace(/\s+/g, " ").trim().replace(/,$/, "") : "";
  const lines = [`${"#".repeat(level)} \`${text(node.getChild("VariableName"))}(${args})\``, ""];
  if (docstring(node, src)) lines.push(...formatDoc(docstring(node, src)), "");
  return lines;
}

/**
 * @brief Render a class and its methods.
 *
 * @param node Class node.
 * @return Markdown lines.
 */
function classDocs(node: Node, src: string): string[] {
  const name = node.getChild("VariableName");
  const lines = [`### \`${name ? src.slice(name.from, name.to) : ""}\``, ""];
  if (docstring(node, src)) lines.push(...formatDoc(docstring(node, src)), "");
  const body = node.getChild("Body");
  if (body) for (const child of functions(body)) lines.push(...functionDocs(child, 4, src));
  return lines;
}

/**
 * @brief Render Markdown API docs for a Python file.
 *
 * @param path Python source file.
 * @return Markdown document.
 */
function pythonDocs(path: string): string {
  const src = readFileSync(path, "utf8");
  const tree = parser.parse(src);
  const lines = [`## ${basename(path)}`, ""];
  if (docstring(tree.topNode, src)) lines.push(...formatDoc(docstring(tree.topNode, src)), "");
  for (let node = tree.topNode.firstChild; node; node = node.nextSibling) {
    const target = node.name === "DecoratedStatement"
      ? node.getChild("FunctionDefinition") ?? node.getChild("ClassDefinition")
      : node;
    if (target?.name === "FunctionDefinition") lines.push(...functionDocs(target, 3, src));
    else if (target?.name === "ClassDefinition") lines.push(...classDocs(target, src));
  }
  return lines.join("\n").trimEnd() + "\n";
}

/**
 * @brief Render one source file as Markdown.
 *
 * @param path Source file.
 * @return Markdown document.
 */
function render(path: string): string {
  if (extname(path) === ".py") return pythonDocs(path);
  return commentDocs(path);
}

/**
 * @brief Document the given paths, or this file when none are given.
 *
 * @param paths Files to document.
 */
function renderCommand(...paths: string[]): void {
  const docs = (paths.length ? paths : [Bun.main]).map((path) => {
    requireFile(path);
    return render(path).trimEnd();
  });
  console.log(docs.join("\n\n"));
}

const SKIP_DIRS = new Set(["__pycache__", "node_modules"]);
const CODE_SUFFIXES = new Set([
  ".py", ".pyw", ".sh", ".bash", ".zsh", ".fish",
  ".js", ".mjs", ".cjs", ".jsx", ".ts", ".tsx",
  ".go", ".rs", ".c", ".h", ".cc", ".cpp", ".cxx", ".hpp", ".hh",
  ".java", ".kt", ".kts", ".scala", ".groovy", ".cs", ".fs", ".fsx",
  ".swift", ".dart", ".rb", ".php", ".lua", ".pl", ".pm", ".r", ".R",
  ".jl", ".sql", ".vim", ".el", ".clj", ".cljs", ".hs", ".ml", ".mli",
  ".zig", ".nim", ".ex", ".exs", ".erl", ".hrl", ".d", ".v",
  ".asm", ".s",
]);

/**
 * @brief Yield source files under a root directory.
 *
 * @note Hidden paths and ``__pycache__`` are skipped.
 * @param root Directory to scan.
 * @return Iterator of source paths.
 */
function* sources(root: string): Generator<string> {
  for (const name of readdirSync(root, { recursive: true }).sort()) {
    const parts = String(name).split(sep);
    if (parts.some((part) => part.startsWith(".") || SKIP_DIRS.has(part))) continue;
    const path = join(root, String(name));
    if (statSync(path, { throwIfNoEntry: false })?.isFile() && CODE_SUFFIXES.has(extname(path))) yield path;
  }
}

/**
 * @brief Document every source file under a folder into one file.
 *
 * @note A relative output path is written inside ``input_dir``.
 * @param inputDir Folder to scan.
 * @param outputFile Markdown file to write.
 */
function generateCommand(inputDir: string, outputFile: string): void {
  if (!outputFile) throw new Error("usage: docgen generate <input_dir> <output_file>");
  requireDirectory(inputDir);
  const docs = [...sources(inputDir)].map((path) => render(path).trimEnd());
  const output = outputFile.startsWith("/") ? outputFile : join(inputDir, outputFile);
  writeFileSync(output, docs.join("\n\n") + "\n");
}

app.command("render", "Render source files as Markdown", renderCommand);
app.command("generate", "Document every source file in a folder", generateCommand);

/**
 * @brief Run the CLI.
 *
 * @return Process exit status.
 */
function main(): number {
  return app.run();
}

if (import.meta.main) process.exit(main());
