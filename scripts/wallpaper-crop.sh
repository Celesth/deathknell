#!/usr/bin/env bash
# Render a panned crop of a wallpaper for the current screen aspect.
# Usage: wallpaper-crop.sh <image> <offset-x> <offset-y> <WxH> [cache-dir]
#
# Offsets are normalised to [-1, 1]: 0 is the centred crop, -1 pins the
# left/top edge and +1 pins the right/bottom edge. The rendered file path is
# printed on stdout so the shell can hand it to the wallpaper backend.
set -euo pipefail

src="${1:-}"
ox="${2:-0}"
oy="${3:-0}"
aspect_arg="${4:-16x9}"
cache="${5:-${XDG_CACHE_HOME:-$HOME/.cache}/deathknell/crops}"

[[ -n "$src" && -f "$src" ]] || { echo "wallpaper-crop: missing image: $src" >&2; exit 2; }
command -v magick >/dev/null 2>&1 || { echo "wallpaper-crop: imagemagick not found" >&2; echo "$src"; exit 0; }

frame="$src[0]"
dims="$(magick identify -format '%w %h\n' "$frame" 2>/dev/null | head -n1 || true)"
if [[ -z "$dims" ]]; then
    dims="$(magick identify -format '%w %h\n' "$src" 2>/dev/null | head -n1 || true)"
    frame="$src"
fi
[[ -n "$dims" ]] || { echo "wallpaper-crop: cannot read image: $src" >&2; echo "$src"; exit 0; }
read -r src_w src_h <<< "$dims"

ratio="$(awk -v a="$aspect_arg" 'BEGIN {
    n = split(a, p, "x");
    if (n == 2 && (p[2] + 0) > 0) print (p[1] + 0) / (p[2] + 0);
    else print 16 / 9;
}')"

read -r crop_w crop_h crop_x crop_y <<< "$(awk \
    -v w="$src_w" -v h="$src_h" -v A="$ratio" -v ox="$ox" -v oy="$oy" 'BEGIN {
        if (ox < -1) ox = -1; if (ox > 1) ox = 1;
        if (oy < -1) oy = -1; if (oy > 1) oy = 1;
        if ((w / h) > A) {
            cw = int(h * A + 0.5); ch = h;
            x = int(((w - cw) / 2) * (1 + ox) + 0.5); y = 0;
        } else {
            cw = w; ch = int(w / A + 0.5);
            x = 0; y = int(((h - ch) / 2) * (1 + oy) + 0.5);
        }
        if (cw < 1) cw = 1; if (ch < 1) ch = 1;
        if (x < 0) x = 0; if (y < 0) y = 0;
        if (x > w - cw) x = w - cw;
        if (y > h - ch) y = h - ch;
        print cw, ch, x, y;
    }')"

stamp="$(stat -c '%s-%Y' -- "$src" 2>/dev/null || echo 0)"
key="$(printf '%s' "$src|$stamp|$crop_w-$crop_h-$crop_x-$crop_y|$aspect_arg" \
    | sha256sum | cut -c1-20)"
mkdir -p "$cache"
out="$cache/$key.jpg"

if [[ -s "$out" ]]; then
    printf '%s\n' "$out"
    exit 0
fi

tmp="$out.tmp.$$"
trap 'rm -f "$tmp"' EXIT
magick "$frame" -crop "${crop_w}x${crop_h}+${crop_x}+${crop_y}" +repage \
    -background black -alpha remove -alpha off -strip -quality 94 "$tmp"
mv -f "$tmp" "$out"
trap - EXIT

printf '%s\n' "$out"
