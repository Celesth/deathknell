#!/usr/bin/env bash
# Take a screenshot and print the path.
# Usage: screenshot.sh <output.png> <full|region>
set -euo pipefail

file="${1:?usage: screenshot.sh <output.png> <full|region>}"
mode="${2:-full}"

command -v grim >/dev/null 2>&1 || { echo "grim is not installed" >&2; exit 3; }
mkdir -p "$(dirname -- "$file")"

if [[ "$mode" == "region" ]]; then
    command -v slurp >/dev/null 2>&1 || { echo "slurp is not installed" >&2; exit 3; }
    # Quickshell children inherit an open stdin pipe; slurp reads it and never
    # reaches Wayland unless stdin is a terminal/closed.
    geom="$(slurp </dev/null)" || exit 1
    grim -g "$geom" "$file"
else
    grim "$file"
fi

echo "$file"
