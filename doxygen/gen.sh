#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
rm -rf ../docs/html
doxygen Doxyfile
