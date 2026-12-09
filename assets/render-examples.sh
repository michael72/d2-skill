#!/usr/bin/env bash
# Re-render all example diagrams to PNG with the bundled d2render wrapper.
set -euo pipefail
cd "$(dirname "$0")"
R=../skills/d2-skill/scripts/d2render
"$R" -f example.d2 -o example.png -- --pad 40
for f in examples/*.d2; do
  layout=dagre
  # sql_table column-to-column edges route more cleanly with ELK
  [[ "$f" == *er-* ]] && layout=elk
  "$R" -f "$f" -o "${f%.d2}.png" -l "$layout" -- --pad 40
done
