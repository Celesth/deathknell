#!/usr/bin/env bash
# Best-effort read of the wallpaper currently displayed by the system.
# Prints an absolute path, or nothing.
set -euo pipefail

if command -v awww >/dev/null 2>&1; then
    awww query 2>/dev/null |
        sed -n 's/.*currently displaying: image: //p' |
        head -n 1
fi
