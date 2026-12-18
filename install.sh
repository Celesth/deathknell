#!/usr/bin/env bash
# Link the source checkout into ~/.config/quickshell/deathknell and put the CLI
# on PATH. Pass --uninstall to remove both links.
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
bin_home="${XDG_BIN_HOME:-$HOME/.local/bin}"
target="$config_home/quickshell/deathknell"
cli="$bin_home/deathknell"

if [[ "${1:-}" == "--uninstall" ]]; then
    [[ -L "$target" ]] && rm -f "$target"
    [[ -L "$cli" ]] && rm -f "$cli"
    echo "deathknell: uninstalled links"
    exit 0
fi

command -v qs >/dev/null 2>&1 || {
    echo "deathknell: quickshell (qs) is required" >&2
    exit 1
}

chmod +x "$repo/bin/deathknell" "$repo/scripts/"*.sh
mkdir -p "$(dirname "$target")" "$bin_home"

if [[ -e "$target" && ! -L "$target" ]]; then
    echo "deathknell: $target exists and is not a symlink; refusing to overwrite" >&2
    exit 1
fi

ln -sfn "$repo" "$target"
ln -sfn "$repo/bin/deathknell" "$cli"

echo "deathknell: config -> $target"
echo "deathknell: cli    -> $cli"
echo
echo "Start it:"
echo "  qs -c deathknell -n -d"
echo "  deathknell start"
echo
echo "Hyprland (Lua config) startup snippet:"
echo '  hl.on("hyprland.start", function() hl.exec_cmd("qs -c deathknell -n -d") end)'
