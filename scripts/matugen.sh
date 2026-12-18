#!/usr/bin/env bash
# Generate the shell palette from an image with matugen.
# Usage: matugen.sh <image> [dark|light] [scheme-type] [prefer]
set -euo pipefail

img="${1:?usage: matugen.sh <image> [mode] [type] [prefer]}"
mode="${2:-dark}"
type="${3:-scheme-tonal-spot}"
prefer="${4:-saturation}"

[[ -f "$img" ]] || { echo "image not found: $img" >&2; exit 2; }
command -v matugen >/dev/null 2>&1 || { echo "matugen is not installed" >&2; exit 3; }

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
template="$here/../matugen/colors.template"
kitty_template="$here/../matugen/kitty.template"
starship_template="$here/../matugen/starship.toml.template"
hypr_template="$here/../matugen/hyprland.lua.template"
fuzzel_template="$here/../matugen/fuzzel.ini.template"
gtk_template="$here/../matugen/gtk.css.template"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/deathknell"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
kitty_out="$config_home/kitty/deathknell-colors.conf"
starship_out="$config_home/starship.toml"
hypr_out="$cache/hyprland.lua"
fuzzel_dir="$config_home/fuzzel"
fuzzel_out="$fuzzel_dir/deathknell.ini"
fuzzel_main="$fuzzel_dir/fuzzel.ini"
gtk3_out="$config_home/gtk-3.0/deathknell.css"
gtk4_out="$config_home/gtk-4.0/deathknell.css"
mkdir -p "$cache" "$(dirname -- "$kitty_out")" "$fuzzel_dir" \
    "$(dirname -- "$gtk3_out")" "$(dirname -- "$gtk4_out")"

toml_escape() {
    printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

cfg="$cache/matugen.toml"
cat >"$cfg" <<EOF
[config]
reload_apps = false

[config.wallpaper]
set = false
command = "true"
arguments = []

[templates.deathknell]
input_path = "$(toml_escape "$template")"
output_path = "$(toml_escape "$cache/colors.json")"

[templates.kitty]
input_path = "$(toml_escape "$kitty_template")"
output_path = "$(toml_escape "$kitty_out")"

[templates.starship]
input_path = "$(toml_escape "$starship_template")"
output_path = "$(toml_escape "$starship_out")"

[templates.hyprland]
input_path = "$(toml_escape "$hypr_template")"
output_path = "$(toml_escape "$hypr_out")"

[templates.fuzzel]
input_path = "$(toml_escape "$fuzzel_template")"
output_path = "$(toml_escape "$fuzzel_out")"

[templates.gtk3]
input_path = "$(toml_escape "$gtk_template")"
output_path = "$(toml_escape "$gtk3_out")"

[templates.gtk4]
input_path = "$(toml_escape "$gtk_template")"
output_path = "$(toml_escape "$gtk4_out")"
EOF

matugen image "$img" \
    --mode "$mode" \
    --type "$type" \
    --prefer "$prefer" \
    --config "$cfg" \
    --quiet

# Keep fuzzel pointed at the generated theme without clobbering the rest of the
# user's config: fuzzel.ini only needs a single include line.
if [[ ! -f "$fuzzel_main" ]]; then
    cat >"$fuzzel_main" <<EOF
[main]
include=~/.config/fuzzel/deathknell.ini
EOF
fi

# Point GTK 3/4 at the generated palette. Replace the old shell's import when
# present; otherwise add ours, preserving any existing rules.
ensure_gtk_import() {
    local file="$1"
    [[ -f "$file" ]] || {
        printf '@import url("deathknell.css");\n' >"$file"
        return
    }
    grep -q 'deathknell\.css' "$file" && return
    cp -n "$file" "$file.bak-deathknell" 2>/dev/null || true
    if grep -q 'zenkaipop-colors\.css' "$file"; then
        sed -i 's/zenkaipop-colors\.css/deathknell.css/' "$file"
    else
        printf '@import url("deathknell.css");\n\n%s\n' "$(cat "$file")" >"$file"
    fi
}
ensure_gtk_import "$config_home/gtk-3.0/gtk.css"
ensure_gtk_import "$config_home/gtk-4.0/gtk.css"

# Apply the new palette to the running compositor. `config-only` skips the
# monitor reload, so borders/decoration update without moving displays.
if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    hyprctl reload config-only >/dev/null 2>&1 || true
fi

echo "$cache/colors.json"
