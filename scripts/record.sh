#!/usr/bin/env bash
# Start a wf-recorder process (exec'd, so SIGINT to the process stops cleanly).
# Usage: record.sh <output.mp4> <screen|region> <fps> <true|false audio>
set -euo pipefail

file="${1:?usage: record.sh <output> <screen|region> <fps> <audio>}"
mode="${2:-screen}"
fps="${3:-60}"
audio="${4:-false}"

command -v wf-recorder >/dev/null 2>&1 || { echo "wf-recorder is not installed" >&2; exit 3; }
mkdir -p "$(dirname -- "$file")"

args=(-f "$file" -r "$fps")
[[ "$audio" == "true" ]] && args+=(-a)

if [[ "$mode" == "region" ]]; then
    command -v slurp >/dev/null 2>&1 || { echo "slurp is not installed" >&2; exit 3; }
    # Quickshell children inherit an open stdin pipe; slurp reads it and never
    # reaches Wayland unless stdin is a terminal/closed.
    geom="$(slurp </dev/null)" || exit 1
    exec wf-recorder -g "$geom" "${args[@]}"
fi

exec wf-recorder "${args[@]}"
