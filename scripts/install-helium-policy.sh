#!/usr/bin/env bash
# Install the root-side helper that lets deathknell's matugen run push the
# generated BrowserThemeColor policy into Helium's managed policy directory
# without prompting for a password on every wallpaper change.
#
# Run once:  scripts/install-helium-policy.sh
set -euo pipefail

user="${SUDO_USER:-$(id -un)}"
policy_dir="/etc/chromium/policies/managed"
helper="/usr/local/bin/deathknell-helium-policy"
sudoers="/etc/sudoers.d/deathknell-helium-policy"

command -v sudo >/dev/null 2>&1 || { echo "sudo is required" >&2; exit 1; }

sudo install -d -m 0755 -o root -g root "$policy_dir"

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
cat >"$tmp" <<'EOF'
#!/bin/sh
# Copy deathknell's generated Helium theme policy into Chromium's managed
# policy directory. Only the JSON file is validated; ownership stays root.
set -eu
src="${1:?usage: deathknell-helium-policy <policy.json>}"
[ -s "$src" ] || exit 2
if command -v jq >/dev/null 2>&1; then
    jq -e . "$src" >/dev/null || exit 3
fi
install -m 0644 -o root -g root "$src" /etc/chromium/policies/managed/deathknell.json
EOF

sudo install -m 0755 -o root -g root "$tmp" "$helper"

printf '%s ALL=(root) NOPASSWD: %s *\n' "$user" "$helper" >"$tmp"
sudo install -m 0440 -o root -g root "$tmp" "$sudoers"
if command -v visudo >/dev/null 2>&1; then
    sudo visudo -cf "$sudoers" >/dev/null
fi

# Push the current palette right away if matugen has already rendered one.
policy="${XDG_CONFIG_HOME:-$HOME/.config}/deathknell/helium-policy.json"
if [[ -s "$policy" ]]; then
    sudo "$helper" "$policy"
fi

if command -v helium-browser >/dev/null 2>&1; then
    timeout 5s helium-browser --refresh-platform-policy --no-startup-window >/dev/null 2>&1 || true
fi

echo "Helium theme policy installed at $policy_dir/deathknell.json"
