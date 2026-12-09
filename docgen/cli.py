#!/usr/bin/env python3
"""@brief Simple CLI framework built on argparse."""

import argparse
import sys
from enum import StrEnum
from pathlib import Path
from typing import Callable

# /// Constants ///
VERSION = "0.1.0"

# /// Colors ///
class Color(StrEnum):
    """@brief ANSI escape codes for terminal output."""

    RESET = "\033[0m"
    BOLD = "\033[1m"
    DIM = "\033[2m"

    RED = "\033[31m"
    GREEN = "\033[32m"
    YELLOW = "\033[33m"
    BLUE = "\033[34m"
    CYAN = "\033[36m"


def color(text: str, value: str) -> str:
    """@brief Wrap text in an ANSI color when stdout is a terminal.

    @param text Text to wrap.
    @param value ANSI escape code to apply.
    @return Colored text, or the plain text when not a TTY.
    """
    if not sys.stdout.isatty():
        return text
    return f"{value}{text}{Color.RESET}"

# /// Logging ///
def info(message: str) -> None:
    """@brief Print an informational message to stdout.

    @param message Message to print.
    """
    print(f"{color('INFO', Color.BLUE)}: {message}")

def success(message: str) -> None:
    """@brief Print a success message to stdout.

    @param message Message to print.
    """
    print(f"{color('OK', Color.GREEN)}: {message}")

def warning(message: str) -> None:
    """@brief Print a warning message to stderr.

    @param message Message to print.
    """
    print(f"{color('WARN', Color.YELLOW)}: {message}", file=sys.stderr)

def error(message: str) -> None:
    """@brief Print an error message to stderr.

    @param message Message to print.
    """
    print(f"{color('ERROR', Color.RED)}: {message}", file=sys.stderr)

def debug(message: str) -> None:
    """@brief Print a dimmed debug message to stdout.

    @param message Message to print.
    """
    print(f"{color('DEBUG', Color.DIM)}: {message}")

# /// CLI
class CLI:
    """@brief Minimal subcommand-based CLI wrapper around argparse."""

    def __init__(
        self,
        name: str,
        description: str = "",
        version: str = VERSION,
    ):
        """@brief Build the root parser.

        @param name Program name shown in usage.
        @param description Program description shown in help.
        @param version Version printed by ``-v``.
        """
        self.parser = argparse.ArgumentParser(
            prog=name,
            description=description,
        )

        self.parser.add_argument(
            "-v", "--version",
            action="version",
            version=f"%(prog)s {version}",
        )

        self.subparsers = self.parser.add_subparsers(
            dest="command",
            title="commands",
        )

        self.commands: dict[str, tuple[Callable, argparse.ArgumentParser]] = {}

    def add_argument(self, *args, **kwargs) -> None:
        """@brief Add an argument to the root parser.

        @param args Positional arguments forwarded to ``add_argument``.
        @param kwargs Keyword arguments forwarded to ``add_argument``.
        """
        self.parser.add_argument(*args, **kwargs)

    def command(
        self,
        name: str,
        description: str = "",
    ) -> Callable[[Callable], argparse.ArgumentParser]:
        """@brief Register a subcommand, returning its parser.

        @param name Subcommand name.
        @param description Subcommand description shown in help.
        @return Decorator that binds a handler and returns its parser.
        """

        def decorator(func: Callable) -> argparse.ArgumentParser:
            """@brief Bind a handler to the new subparser.

            @param func Command handler.
            @return The subcommand's parser instance.
            """
            parser = self.subparsers.add_parser(
                name,
                help=description,
                description=description,
            )

            self.commands[name] = (func, parser)
            return parser

        return decorator

    def run(self) -> int:
        """@brief Parse arguments and dispatch the selected command.

        @return Process exit status.
        """
        args = self.parser.parse_args()

        if not args.command:
            self.parser.print_help()
            return 0

        func, parser = self.commands[args.command]

        try:
            return func(args) or 0
        except KeyboardInterrupt:
            warning("Interrupted")
            return 130
        except Exception as exc:
            error(str(exc))
            return 1

# /// Utilities ///
def require_file(path: Path) -> Path:
    """@brief Ensure a path is an existing file.

    @param path Path to check.
    @return The path when valid.
    @raise FileNotFoundError If the path is not a file.
    """
    if not path.is_file():
        raise FileNotFoundError(f"File not found: {path}")
    return path

def require_directory(path: Path) -> Path:
    """@brief Ensure a path is an existing directory.

    @param path Path to check.
    @return The path when valid.
    @raise NotADirectoryError If the path is not a directory.
    """
    if not path.is_dir():
        raise NotADirectoryError(f"Directory not found: {path}")
    return path
