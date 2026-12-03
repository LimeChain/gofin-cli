#!/bin/sh
# Render every Mermaid block of a Markdown document to a PNG, so the diagrams can be looked at.
#
# usage: render-mermaid.sh <document.md> [output-directory]
#
# Each document gets its own folder, <output-directory>/<document name>/, emptied on every run.
# Without an output directory the images go to .context/renders when git ignores that path in the
# current repository, and otherwise to a temporary folder, so renders never show up as files to
# commit. Uses mmdc when it is installed, otherwise fetches the Mermaid CLI with npx (needs
# Node.js, and the network on first use).
#
# Prints one line per diagram, "<png> ok" or "<png> FAILED", and exits 1 if any failed, 2 on a
# usage or setup error.

set -u

doc="${1:?usage: render-mermaid.sh <document.md> [output-directory]}"
[ -f "$doc" ] || { echo "no such file: $doc" >&2; exit 2; }

if [ -n "${2:-}" ]; then
  base="$2"
elif git check-ignore -q .context/renders 2>/dev/null; then
  base=".context/renders"
else
  base="${TMPDIR:-/tmp}/c4-architecture-renders"
fi

name="$(basename "$doc" .md)"
out="$base/$name"
rm -rf "$out" && mkdir -p "$out" || { echo "cannot prepare $out" >&2; exit 2; }

awk -v prefix="$out/" '
  /^[ \t]*```mermaid[ \t]*$/ { n++; file = sprintf("%s%02d.mmd", prefix, n); inside = 1; next }
  /^[ \t]*```[ \t]*$/        { if (inside) close(file); inside = 0 }
  inside                     { print > file }
' "$doc" || { echo "could not read the diagrams of $doc" >&2; exit 2; }

if command -v mmdc >/dev/null 2>&1; then
  render() { mmdc "$@"; }
else
  render() { npx -y -p @mermaid-js/mermaid-cli mmdc "$@"; }
fi

failed=0
found=0
for src in "$out"/*.mmd; do
  [ -f "$src" ] || continue
  found=1
  png="${src%.mmd}.png"
  if render -i "$src" -o "$png" -s 2 -b white >"$src.log" 2>&1; then
    echo "$png ok"
    rm -f "$src.log"
  else
    echo "$png FAILED (see $src.log)"
    failed=1
  fi
done

[ "$found" -eq 1 ] || echo "no mermaid blocks in $doc"
exit "$failed"
