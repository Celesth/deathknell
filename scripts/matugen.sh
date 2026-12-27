#!/usr/bin/env bash
# Generate the shell palette from an image with matugen.
# Usage: matugen.sh <image> [dark|light] [scheme-type] [prefer] [color|monochrome]
set -euo pipefail

img="${1:?usage: matugen.sh <image> [mode] [type] [prefer] [palette]}"
mode="${2:-dark}"
type="${3:-scheme-tonal-spot}"
prefer="${4:-saturation}"
palette="${5:-color}"

# iOS UI mode forces matugen into its monochrome scheme for both dark and light.
mono=0
if [[ "$palette" == "monochrome" || "$palette" == "ios" ]]; then
    type="scheme-monochrome"
    mono=1
fi

[[ -f "$img" ]] || { echo "image not found: $img" >&2; exit 2; }
command -v matugen >/dev/null 2>&1 || { echo "matugen is not installed" >&2; exit 3; }

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
template="$here/../matugen/colors.template"
kitty_template="$here/../matugen/kitty.template"
starship_template="$here/../matugen/starship.toml.template"
hypr_template="$here/../matugen/hyprland.lua.template"
fuzzel_template="$here/../matugen/fuzzel.ini.template"
gtk_template="$here/../matugen/gtk.css.template"
kde_template="$here/../matugen/dolphin.colors.template"
btop_template="$here/../matugen/btop.theme.template"
helium_policy_template="$here/../matugen/helium-policy.json.template"
helium_css_template="$here/../matugen/helium.userChrome.css.template"
nvim_template="$here/../matugen/nvim-colorscheme.lua.template"
nvim_plugin_src="$here/../nvim/deathknell.lua"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/deathknell"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
kitty_out="$config_home/kitty/deathknell-colors.conf"
starship_out="$config_home/starship.toml"
hypr_out="$cache/hyprland.lua"
fuzzel_dir="$config_home/fuzzel"
fuzzel_out="$fuzzel_dir/deathknell.ini"
fuzzel_main="$fuzzel_dir/fuzzel.ini"
gtk3_out="$config_home/gtk-3.0/deathknell.css"
gtk4_out="$config_home/gtk-4.0/deathknell.css"
kde_out="$data_home/color-schemes/Deathknell.colors"
btop_dir="$config_home/btop"
btop_out="$btop_dir/themes/deathknell.theme"
btop_conf="$btop_dir/btop.conf"
helium_dir="$config_home/deathknell"
helium_policy_out="$helium_dir/helium-policy.json"
helium_css_out="$cache/helium-userChrome.css"
helium_root="$config_home/net.imput.helium"
nvim_dir="$config_home/nvim"
nvim_out="$nvim_dir/colors/deathknell.lua"
nvim_plugin_out="$nvim_dir/lua/plugins/deathknell.lua"
mkdir -p "$cache" "$(dirname -- "$kitty_out")" "$fuzzel_dir" \
    "$(dirname -- "$gtk3_out")" "$(dirname -- "$gtk4_out")" \
    "$(dirname -- "$kde_out")" "$(dirname -- "$btop_out")" "$helium_dir" \
    "$(dirname -- "$nvim_out")" "$(dirname -- "$nvim_plugin_out")"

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

[templates.kde]
input_path = "$(toml_escape "$kde_template")"
output_path = "$(toml_escape "$kde_out")"

[templates.btop]
input_path = "$(toml_escape "$btop_template")"
output_path = "$(toml_escape "$btop_out")"

[templates.helium_policy]
input_path = "$(toml_escape "$helium_policy_template")"
output_path = "$(toml_escape "$helium_policy_out")"

[templates.helium_userchrome]
input_path = "$(toml_escape "$helium_css_template")"
output_path = "$(toml_escape "$helium_css_out")"

[templates.nvim]
input_path = "$(toml_escape "$nvim_template")"
output_path = "$(toml_escape "$nvim_out")"
EOF

matugen image "$img" \
    --mode "$mode" \
    --type "$type" \
    --prefer "$prefer" \
    --config "$cfg" \
    --quiet

# Material's monochrome scheme still pins its semantic error palette to red.
# In iOS UI mode we post-process every generated file so the whole matugen
# output (shell, terminal, GTK, KDE, btop, Helium, Neovim) is truly grayscale.
if [[ "$mono" == 1 ]]; then
    python3 - "$cache/colors.json" "$kitty_out" "$starship_out" "$hypr_out" \
        "$fuzzel_out" "$gtk3_out" "$gtk4_out" "$kde_out" "$btop_out" \
        "$helium_policy_out" "$helium_css_out" "$nvim_out" <<'MONO_PY'
import re
import sys
from pathlib import Path

def gray_hex(h):
    r, g, b = int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)
    y = round(0.299 * r + 0.587 * g + 0.114 * b)
    s = f"{y:02x}"
    return s + s + s

for name in sys.argv[1:]:
    p = Path(name)
    if not p.exists():
        continue
    text = p.read_text()
    original = text
    text = re.sub(
        r"#([0-9A-Fa-f]{6})([0-9A-Fa-f]{2})?",
        lambda m: "#" + gray_hex(m.group(1)) + (m.group(2) or ""),
        text,
    )
    text = re.sub(
        r"\b(rgba|rgb)\(([0-9A-Fa-f]{6})([0-9A-Fa-f]{2})?\)",
        lambda m: m.group(1) + "(" + gray_hex(m.group(2)) + (m.group(3) or "") + ")",
        text,
    )
    def repl_triplet(m):
        r, g, b = int(m.group(2)), int(m.group(3)), int(m.group(4))
        y = round(0.299 * r + 0.587 * g + 0.114 * b)
        return f"{m.group(1)}{y},{y},{y}"
    text = re.sub(
        r"(?m)^([^=\n]*=)(\d{1,3}),(\d{1,3}),(\d{1,3})(\s*)$",
        repl_triplet,
        text,
    )
    if text != original:
        p.write_text(text)
MONO_PY
fi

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

# KDE/Dolphin follow a colour scheme in the XDG data dir. Alternate the scheme
# name on every run so plasma-apply-colorscheme always sees a change and sends
# the palette-changed signals to open Dolphin windows.
kde_notify() {
    if command -v gdbus >/dev/null 2>&1; then
        gdbus emit --session --object-path /KGlobalSettings \
            --signal org.kde.KGlobalSettings.notifyChange 0 0 >/dev/null 2>&1 || true
        gdbus emit --session --object-path /kdeglobals \
            --signal org.kde.kconfig.notify.ConfigChanged \
            "{'kdeglobals': []}" >/dev/null 2>&1 || true
    elif command -v dbus-send >/dev/null 2>&1; then
        dbus-send --session --type=signal /KGlobalSettings \
            org.kde.KGlobalSettings.notifyChange int32:0 int32:0 >/dev/null 2>&1 || true
    fi
}

kde_publish() {
    local base="$data_home/color-schemes/Deathknell.colors"
    local slot out
    [[ -s "$base" ]] || return 1
    if [[ "$(cat "$cache/kde-slot" 2>/dev/null)" == A ]]; then slot=B; else slot=A; fi
    kde_scheme="Deathknell$slot"
    out="$data_home/color-schemes/$kde_scheme.colors"
    sed -e "s/^Name=Deathknell$/Name=$kde_scheme/" \
        -e "s/^ColorScheme=Deathknell$/ColorScheme=$kde_scheme/" "$base" >"$out"
    printf '%s\n' "$slot" >"$cache/kde-slot"
}

kde_commit_manual() {
    local kdeglobals="$config_home/kdeglobals"
    if command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file kdeglobals --group General --key ColorScheme \
            "$kde_scheme" >/dev/null 2>&1 || true
    fi
    grep -q "^ColorScheme=$kde_scheme$" "$kdeglobals" 2>/dev/null && return 0
    if [[ -f "$kdeglobals" ]]; then
        if grep -q '^ColorScheme=' "$kdeglobals"; then
            sed -i "s/^ColorScheme=.*/ColorScheme=$kde_scheme/" "$kdeglobals"
        elif grep -q '^\[General\]' "$kdeglobals"; then
            sed -i "/^\[General\]/a ColorScheme=$kde_scheme" "$kdeglobals"
        else
            printf '\n[General]\nColorScheme=%s\n' "$kde_scheme" >>"$kdeglobals"
        fi
    else
        printf '[General]\nColorScheme=%s\n' "$kde_scheme" >"$kdeglobals"
    fi
}

apply_kde_scheme() {
    kde_publish || return 0
    if command -v plasma-apply-colorscheme >/dev/null 2>&1 &&
        plasma-apply-colorscheme "$kde_scheme" >/dev/null 2>&1; then
        kde_notify
        return 0
    fi
    kde_commit_manual
    kde_notify
}
apply_kde_scheme

# Point btop at the generated theme without disturbing the rest of its config.
set_btop_theme() {
    local theme='deathknell.theme'
    [[ -s "$btop_out" ]] || return 0
    if [[ -f "$btop_conf" ]]; then
        if grep -qE '^[[:space:]]*color_theme[[:space:]]*=' "$btop_conf"; then
            sed -i -E "s|^[[:space:]]*color_theme[[:space:]]*=.*|color_theme = \"$theme\"|" "$btop_conf"
        else
            printf '\ncolor_theme = "%s"\n' "$theme" >>"$btop_conf"
        fi
    else
        printf 'color_theme = "%s"\n' "$theme" >"$btop_conf"
    fi
}
set_btop_theme

# Helium follows Chromium's BrowserThemeColor policy. The managed policy
# directory is root-owned; run scripts/install-helium-policy.sh once to install
# a small root helper + sudoers rule so matugen can update that one file
# without prompting. Until then the generated JSON stays in
# ~/.config/deathknell/helium-policy.json. A userChrome.css is also written to
# each profile for CSS loaders that expect that path.
install_helium_policy() {
    local dir="/etc/chromium/policies/managed"
    local helper="/usr/local/bin/deathknell-helium-policy"
    [[ -s "$helium_policy_out" ]] || return 0
    if [[ -x "$helper" ]] && command -v sudo >/dev/null 2>&1; then
        sudo -n "$helper" "$helium_policy_out" >/dev/null 2>&1 || true
    elif [[ -d "$dir" && -w "$dir" ]]; then
        install -m 0644 "$helium_policy_out" "$dir/deathknell.json" 2>/dev/null || true
    fi
    if command -v helium-browser >/dev/null 2>&1; then
        timeout 5s helium-browser --refresh-platform-policy --no-startup-window >/dev/null 2>&1 || true
    fi
}
install_helium_policy

install_helium_userchrome() {
    local src="$helium_css_out" pref profile
    [[ -s "$src" ]] || return 0
    for pref in "$helium_root"/*/Preferences; do
        [[ -f "$pref" ]] || continue
        profile="$(dirname -- "$pref")"
        mkdir -p "$profile/chrome"
        install -m 0644 "$src" "$profile/chrome/userChrome.css" 2>/dev/null ||
            cp "$src" "$profile/chrome/userChrome.css"
    done
}
install_helium_userchrome

# Install the LazyVim plugin spec that selects ~/.config/nvim/colors/deathknell.lua
# and live-reloads it when matugen rewrites the file.
install_nvim_plugin() {
    [[ -f "$nvim_plugin_src" ]] || return 0
    if [[ ! -f "$nvim_plugin_out" ]] || ! cmp -s "$nvim_plugin_src" "$nvim_plugin_out"; then
        install -m 0644 "$nvim_plugin_src" "$nvim_plugin_out"
    fi
}
install_nvim_plugin

# Apply the new palette to the running compositor. `config-only` skips the
# monitor reload, so borders/decoration update without moving displays.
if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    hyprctl reload config-only >/dev/null 2>&1 || true
fi

echo "$cache/colors.json"
