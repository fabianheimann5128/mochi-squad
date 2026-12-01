#!/bin/bash
# Copies the documentation of mochi-squad.com into the app (Resources/Docs), so both always say the same.
#
#   tools/sync-docs.sh            # copy from ../mochi-squad-website-v2/docs-src (or $MOCHI_WEBSITE/docs-src)
#   tools/sync-docs.sh --check    # only compare; exits 1 if the app's copy differs from the website
#
# The website stays the source: edit the docs there (docs-src/*.md, docs-src/de/*.md, nav.txt), then run this.
set -euo pipefail
cd "$(dirname "$0")/.."
site="${MOCHI_WEBSITE:-$(cd .. && pwd)/mochi-squad-website-v2}"
src="$site/docs-src"
dst="Resources/Docs"
if [[ ! -f "$src/nav.txt" ]]; then
    echo "No website docs at $src (set MOCHI_WEBSITE to the website's folder)." >&2
    exit 2
fi
if [[ "${1:-}" == "--check" ]]; then
    if diff -rq -x '.*' "$src" "$dst" >/dev/null; then echo "Docs match the website."; exit 0; fi
    echo "The app's docs differ from the website; run tools/sync-docs.sh:" >&2
    diff -rq -x '.*' "$src" "$dst" >&2 || true
    exit 1
fi
rm -rf "$dst"
mkdir -p "$dst/de"
cp "$src"/nav.txt "$src"/*.md "$dst/"
cp "$src"/de/*.md "$dst/de/"
echo "Copied $(ls "$dst"/*.md | wc -l | tr -d ' ') pages (+ $(ls "$dst"/de/*.md | wc -l | tr -d ' ') German) from $src."
