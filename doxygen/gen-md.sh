#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"

if ! command -v doxybook2 >/dev/null 2>&1; then
    echo "doxybook2 not found: https://github.com/matusnovak/doxybook2/releases" >&2
    exit 1
fi

rm -rf ../docs/html ../docs/xml ../docs/md
doxygen Doxyfile
mkdir -p ../docs/md
doxybook2 -q -i ../docs/xml -o ../docs/md \
    --config-data '{"mainPageName":"index","mainPageInRoot":true}'
python3 fix-md-links.py ../docs/md/index.md
