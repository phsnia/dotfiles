/**
 * @brief Simple CLI framework.
 *
 * @note Parses the first positional as a subcommand and passes the rest to it.
 */
import { statSync } from "node:fs";

export const VERSION = "0.1.0";

const RESET = "\x1b[0m";

/**
 * @brief Wrap text in an ANSI color when stdout is a terminal.
 *
 * @param text Text to wrap.
 * @param value ANSI escape code to apply.
 * @return Colored text, or the plain text when not a TTY.
 */
export function color(text: string, value: string): string {
  return process.stdout.isTTY ? `${value}${text}${RESET}` : text;
}

/**
 * @brief Print an error message to stderr.
 *
 * @param message Message to print.
 */
export function error(message: string): void {
  console.error(`${color("ERROR", "\x1b[31m")}: ${message}`);
}

type Handler = (...args: string[]) => number | void;

/**
 * @brief Minimal subcommand-based CLI.
 */
export class CLI {
  private commands = new Map<string, { description: string; handler: Handler }>();

  /**
   * @brief Build the CLI.
   *
   * @param name Program name shown in usage.
   * @param description Program description shown in help.
   * @param version Version printed by ``-v``.
   */
  constructor(
    private name: string,
    private description = "",
    private version = VERSION,
  ) {}

  /**
   * @brief Register a subcommand.
   *
   * @param name Subcommand name.
   * @param description Subcommand description shown in help.
   * @param handler Command handler.
   */
  command(name: string, description: string, handler: Handler): void {
    this.commands.set(name, { description, handler });
  }

  /**
   * @brief Parse arguments and dispatch the selected command.
   *
   * @return Process exit status.
   */
  run(argv = Bun.argv.slice(2)): number {
    const [name, ...rest] = argv;
    if (name === "-v" || name === "--version") {
      console.log(`${this.name} ${this.version}`);
      return 0;
    }
    if (name === "-h" || name === "--help") {
      this.help();
      return 0;
    }
    const command = name ? this.commands.get(name) : undefined;
    if (!command) {
      this.help();
      return name ? 2 : 0;
    }
    try {
      return command.handler(...rest) ?? 0;
    } catch (err) {
      error((err as Error).message);
      return 1;
    }
  }

  /**
   * @brief Print usage for the CLI and its commands.
   */
  help(): void {
    const rows = [...this.commands].map(([name, { description }]) => `  ${name.padEnd(10)} ${description}`);
    console.log([`${this.name}: ${this.description}`, "", `usage: ${this.name} <command> [args]`, "", "commands:", ...rows].join("\n"));
  }
}

/**
 * @brief Ensure a path is an existing file.
 *
 * @param path Path to check.
 * @return The path when valid.
 * @raise FileNotFoundError If the path is not a file.
 */
export function requireFile(path: string): string {
  if (!statSync(path, { throwIfNoEntry: false })?.isFile()) {
    throw new Error(`File not found: ${path}`);
  }
  return path;
}

/**
 * @brief Ensure a path is an existing directory.
 *
 * @param path Path to check.
 * @return The path when valid.
 * @raise NotADirectoryError If the path is not a directory.
 */
export function requireDirectory(path: string): string {
  if (!statSync(path, { throwIfNoEntry: false })?.isDirectory()) {
    throw new Error(`Directory not found: ${path}`);
  }
  return path;
}
