#!/usr/bin/env python3
"""Doxygen input filter: turn `##` doc blocks in shell files into C comments."""
import sys


def convert(text):
    out = []
    inside = False
    for line in text.splitlines(keepends=True):
        if line.strip() == "##":
            out.append("/**\n" if not inside else " */\n")
            inside = not inside
        elif inside and line.lstrip().startswith("#"):
            index = line.index("#")
            out.append(line[:index] + " *" + line[index + 1:])
        else:
            out.append(line)
    return "".join(out)


def main():
    with open(sys.argv[1], encoding="utf-8") as handle:
        sys.stdout.write(convert(handle.read()))


if __name__ == "__main__":
    main()
