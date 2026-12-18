#!/usr/bin/env bash
# Apply a wallpaper with whichever backend the system has.
# Usage: wallpaper-set.sh <image> [auto|awww|hyprpaper|swaybg]
#        wallpaper-set.sh --detect
set -euo pipefail

have() { command -v "$1" >/dev/null 2>&1; }

detect() {
    if have awww; then
        echo awww
    elif have hyprpaper; then
        echo hyprpaper
    elif have swaybg; then
        echo swaybg
    else
        echo none
    fi
}

if [[ "${1:-}" == "--detect" ]]; then
    detect
    exit 0
fi

img="${1:-}"
tool="${2:-auto}"

[[ -n "$img" ]] || { echo "usage: wallpaper-set.sh <image> [tool]" >&2; exit 2; }
[[ -f "$img" ]] || { echo "wallpaper not found: $img" >&2; exit 3; }

abs="$(realpath -e -- "$img")"
[[ "$tool" == "auto" ]] && tool="$(detect)"

case "$tool" in
    awww)
        if ! awww query >/dev/null 2>&1; then
            setsid awww-daemon >/dev/null 2>&1 </dev/null &
            for _ in $(seq 1 20); do
                awww query >/dev/null 2>&1 && break
                sleep 0.05
            done
        fi
        awww img "$abs" --transition-type any --transition-duration 0.6
        ;;
    hyprpaper)
        hyprctl hyprpaper preload "$abs" >/dev/null 2>&1 || true
        hyprctl hyprpaper wallpaper ",$abs" >/dev/null
        ;;
    swaybg)
        pkill -x swaybg 2>/dev/null || true
        setsid swaybg -i "$abs" -m fill >/dev/null 2>&1 </dev/null &
        ;;
    none)
        echo "no wallpaper backend found (install awww, hyprpaper or swaybg)" >&2
        exit 4
        ;;
    *)
        echo "unknown wallpaper backend: $tool" >&2
        exit 2
        ;;
esac

echo "set $abs via $tool"
