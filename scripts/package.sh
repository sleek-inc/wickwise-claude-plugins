#!/usr/bin/env bash
# Zips a plugin into dist/<name>.plugin for upload to Claude Desktop.
# Usage: scripts/package.sh [plugin-name]   (default: wickwise)
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
name="${1:-wickwise}"
src="$root/plugins/$name"
out="$root/dist/$name.plugin"

[ -f "$src/.claude-plugin/plugin.json" ] || { echo "No plugin at $src" >&2; exit 1; }
mkdir -p "$root/dist"
rm -f "$out"

if command -v zip >/dev/null 2>&1; then
  (cd "$src" && zip -qr "$out" . -x '*.DS_Store')
else
  python3 - "$src" "$out" <<'PY'
import os, sys, zipfile
src, out = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for base, _, files in os.walk(src):
        for f in sorted(files):
            if f == ".DS_Store":
                continue
            path = os.path.join(base, f)
            z.write(path, os.path.relpath(path, src))
PY
fi
echo "$out"
