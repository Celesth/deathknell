# deathknell

A small, opinionated Quickshell configuration for Hyprland: a floating
capsule bar, a wallpaper picker with matugen colouring, and one CLI for
everything the shell can do.

Built for **Quickshell 0.3.2** and **Hyprland 0.57**.

```
shell.qml
├── modules/bar              floating capsule bar
├── modules/wallpaper        full-screen wallpaper picker
├── modules/settings         settings overlay
├── modules/notifications    centre panel + toasts
├── modules/launcher         SUPER launcher: HyperOS-style app drawer
├── modules/quicktiles       corner-swipe Quick Tiles control centre
├── services/                config, theme, wallpaper, audio, MPRIS, recording
├── components/              capsule / switch / slider / text field primitives
├── ipc/                     Quickshell IPC targets
├── scripts/                 system glue (wallpaper, matugen, grim, wf-recorder)
├── matugen/                   palette, kitty, starship, hyprland, fuzzel, GTK, KDE,
│                              btop, Helium and Neovim templates
├── nvim/                      LazyVim plugin spec for the generated colorscheme
└── bin/deathknell           CLI
```

## Install

```sh
./install.sh
deathknell start
```

`install.sh` symlinks this directory to
`~/.config/quickshell/deathknell` and the CLI to `~/.local/bin/deathknell`.
Uninstall with `./install.sh --uninstall`.

### Start with Hyprland

The live integration for this machine lives in `~/.config/hypr/deathknell/`
(`core.lua`, `lifecycle.lua`, `bindings.lua`, `rules.lua`, plus a small
fuzzel power menu). `~/.config/hypr/hyprland.lua` loads it with:

```lua
local source = debug.getinfo(1, "S").source
local config_dir = source:sub(1, 1) == "@" and source:sub(2):match("(.*/)") or "./"
package.path = config_dir .. "?.lua;" .. package.path

require("deathknell.core")
require("deathknell.lifecycle")
require("deathknell.bindings")
require("deathknell.rules")
```

The startup entry itself is:

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -c deathknell -n -d")
end)
```

Classic `hyprland.conf`:

```conf
exec-once = qs -c deathknell -n -d
```

### Included keybinds

```lua
SUPER (tap)             deathknell launcher toggle
SUPER + W               deathknell wallpaper picker
SUPER + CTRL + T        deathknell wallpaper picker
SUPER + CTRL + ALT + T  deathknell wallpaper random
SUPER + I               deathknell settings toggle
SUPER + A               deathknell settings show
SUPER + B               deathknell bar toggle
SUPER + N               deathknell notifications toggle
SUPER + C               deathknell quicktiles toggle
SUPER + SHIFT + N       deathknell notifications dnd toggle
SUPER + R               deathknell recording toggle screen config
SUPER + CTRL + R        deathknell recording toggle screen config
SUPER + SHIFT + R       deathknell recording toggle region config
SUPER + SHIFT + S       deathknell recording screenshot region
SUPER + CTRL + SHIFT + S deathknell recording screenshot full
SUPER + CTRL + SHIFT + D deathknell theme toggle
SUPER + CTRL + SHIFT + R deathknell restart
```

## The bar

The default bar is a HyperOS-inspired frosted shelf: one continuous floating
glass surface across the top with a soft accent halo, glossy sheen and bright
inner rim. Everything lives inside that single shelf:

- **Left**: a HyperOS-style workspace strip with a sliding gradient pill that
  glides between slots (occupied workspaces get an accent dot), a hairline
  divider, and a stacked clock (`h:mm AM/PM` over `weekday, day month`; switch
  to 24-hour in Settings).
- **Centre**: the focused window's title sits inline on the main shelf itself
  (no separate capsule or island). When a player is active, compact
  now-playing controls appear beside it inline: artwork, track/artist, playing
  indicator and previous / play-pause / next controls. Hidden when neither
  title nor media is shown.
- **Right**: the system tray embedded directly in the shelf (only appears when
  an app publishes a StatusNotifier icon; left click activates, right click
  opens the app's DBus menu, the wheel scrolls) followed by squircle
  quick-control tiles: notification bell with unread badge (left click opens
  the notification centre, right click toggles do-not-disturb), wallpaper
  picker, and settings. Tiles lift on hover and squish on press.

In iOS UI mode the bar switches to separate liquid-glass capsules instead: the
clock and a segmented workspace control on the left, the window title and
compact live now-playing inline in the centre (no dedicated title island), and
one unified glass status dock on the right.

### Caelestia sidebar layout

Settings → Appearance → **Bar layout** (or `deathknell bar style caelestia`)
switches the bar to a Caelestia-inspired vertical sidebar on the left edge,
blurred behind by Hyprland. Floating rounded islands stack downwards:

- the Arch launcher logo at the top (tap to open the app drawer);
- a vertical workspace capsule of five shape markers (tiny dots for empty,
  soft squares for occupied, a primary pill sliding behind the focused one),
  with scroll-to-switch;
- the focused window's app glyph above a 90°-rotated, elided title centred in
  the spare height;
- an optional compact vertical now-playing capsule (artwork plus previous /
  play-pause / next);
- the SystemTray icons, the tertiary calendar + stacked hour / minute clock,
  and a status capsule with audio (click mute, scroll volume), Wi-Fi,
  Bluetooth and laptop battery;
- a quick-actions capsule (notification bell with unread badge, wallpaper
  picker, settings) and the power button opening the fuzzel power menu.

`deathknell bar style hyperos` returns to the top shelf; `deathknell bar style
toggle` flips between them, and `bar.style` is stored in `config.json`. iOS UI
mode always keeps its own glass bar regardless of this setting. The choice is
also exposed over IPC (`bar style <hyperos|caelestia|toggle>`) and in the
Settings search.

The bar stores its settings in `~/.config/deathknell/config.json`
(created on first start). The settings overlay groups options into Material-style
cards and has a centred global search that filters every card live. Its **UI
size** slider scales the bar, wallpaper picker and settings panel live.

## Launcher (app drawer)

Tap **SUPER** (either side) to open deathknell's own HyperOS-style app drawer.
A large frosted-glass sheet slides and scales into the centre of the active
monitor under the bar, with a search capsule at the top and a six-column grid
of squircle app tiles below. Opening eases out while the tiles cascade in with
a short stagger; closing eases in and reverses the motion. Only the visible
grid rows are instantiated by `GridView`, and there is no physics loop or
canvas repaint, so the drawer is cheap when open and idle when closed.

Type to filter; the best matches fill the grid and the selected tile is
highlighted. `←` / `→`, `↑` / `↓`, `Tab` / `Shift + Tab`, `PgUp` / `PgDn` and
`Home` / `End` move the selection, `Enter` launches it, clicking a tile
launches that app, and the mouse wheel scrolls the grid. `Esc` or clicking
outside closes the drawer. With no query, the whole app list is browsable in
alphabetical order. The sheet is listed in the Hyprland blur layer rule so the
desktop behind it is softly blurred.

`deathknell launcher toggle|open|close|status` drives the same overlay; `SUPER`
is bound to `deathknell launcher toggle`.

## Quick Tiles

Swipe **down from the top-right corner** with the mouse (or press `SUPER + C`,
or run `deathknell quicktiles toggle`) to pull down the Quick Tiles control
centre. A slim invisible hot corner sits in the top-right margin so bar
buttons stay clickable, and the panel drops in with a smooth ease-out and
slides away with ease-in.

The panel gathers the shell's common actions in one frosted sheet:

- **Record Screen / Record Region** — start `wf-recorder` for the full display
  or a `slurp` region, with a live elapsed timer; tap while recording to stop.
- **Screenshot / Screenshot Region** — capture with `grim` (or `slurp` for a
  region); the panel closes first so it never appears in the capture. Right
  click the Screenshot tile for a region capture.
- **Compact toggles** — do-not-disturb, dark/light theme, iOS UI mode and bar
  visibility.
- **Volume** — mute button and live output slider.
- **Shortcuts** — jump to the wallpaper picker, app drawer or settings.
- A status line shows the active recording, last screenshot or any error. The
  panel hides notifications and can be dismissed with `Esc` or by clicking
  outside.

`deathknell quicktiles toggle|open|close|status` drives the same panel over IPC.

## iOS UI mode

Settings → Appearance → **iOS UI mode** (or `deathknell theme ios on`) switches
the shell to an iOS-inspired design in both dark and light themes:

- flat grouped cards with uppercase section headers and hairline row dividers
  in Settings, the wallpaper picker, notifications and tray menus;
- liquid-glass capsules in the bar, search field and panels, with plain
  monochrome glyphs instead of filled Material surfaces. The iOS bar puts the
  clock and a segmented workspace control on the left, the window title and
  compact now-playing inline in the centre, and a single unified status dock
  (tray, bell, wallpaper, settings) on the right;
- wide green iOS switches with a stretch-on-press thumb, and sliding pill
  segmented controls for Dark / Light and other choices;
- a true monochrome matugen palette (`scheme-monochrome`) for both dark and
  light, with every generated file post-processed to grayscale so even
  semantic error colours stay black/white. Terminal, GTK, KDE, fuzzel, btop,
  Helium and Neovim all follow it.

The setting is stored as `ui.ios` in `~/.config/deathknell/config.json` and
toggling it re-runs matugen with the new palette mode. `deathknell theme ios`
also accepts `on`, `off` and `toggle`.

## Notifications

deathknell owns `org.freedesktop.Notifications` while it runs, so
`notify-send`, browsers, chat apps and so on show up in the shell:

- **Toasts** appear under the bell for a few seconds (configurable via
  `notifications.toastTimeout`). Click one to open the centre; the × hides just
  that toast. Critical notifications use the error colour and ignore DND.
- The **centre** (`SUPER + N` or the bell) keeps up to
  `notifications.maxHistory` notifications with app icon, body, timestamp and
  any action buttons. `Clear all` empties it, `×` dismisses one.
- **Do not disturb** (toggle in the centre, right-click the bell, or
  `SUPER + SHIFT + N`) stops toasts while still recording history.
- Escape closes the panel. The badge clears when the centre is opened.

Tracked notifications survive `deathknell reload` via Quickshell's
`keepOnReload`, but the in-memory history is rebuilt after a full restart.

## System tray

The tray capsule is provided by `Quickshell.Services.SystemTray`: Quickshell
registers the StatusNotifier host/watcher, so any SNI app (blueman, Nextcloud,
Steam, ...) appears automatically — no extra daemon. It hides itself (width 0)
when there are no items or when `bar.showTray` is off.

## Wallpaper picker

`deathknell wallpaper picker` (or the gear → Browse) opens a full-screen
selector over the default directory:

```
~/Pictures/Wallpapers
```

Click a thumbnail to apply it, double-click to apply and close. Search filters
by filename. The picker shows the current wallpaper and the active backend.

**Right-click a thumbnail** to open the framing editor: drag the image
horizontally/vertically, with rule-of-thirds guides, then press Apply. The
offset is stored per wallpaper and is rendered with ImageMagick into
`~/.cache/deathknell/crops/` so every backend (awww, hyprpaper, swaybg) sees
the same framing. `deathknell wallpaper adjust [path]` opens the same editor
from a script.

Backends are detected automatically in this order:

1. `awww` (starts `awww-daemon` if it is not running)
2. `hyprpaper`
3. `swaybg`

You can force one in settings or with
`deathknell wallpaper tool awww`.

### Matugen

With `wallpaper.matugen` on (default), applying a wallpaper runs matugen and
writes a compact palette to `~/.cache/deathknell/colors.json`. The shell watches
that file, so the bar, picker and settings recolour immediately. The template is
`matugen/colors.template`; add keys there if you want more colours exposed.

The same run also themes the terminal stack:

- `matugen/kitty.template` → `~/.config/kitty/deathknell-colors.conf`
  (included from `~/.config/kitty/kitty.conf`). Foreground, background,
  cursor, selection, borders, tabs and the 16 ANSI colours follow the wallpaper.
- `matugen/starship.toml.template` → `~/.config/starship.toml`, a two-line
  prompt (directory · git branch/status · right-aligned clock · `❯`) built on a
  matugen-derived `deathknell` palette.
- `matugen/hyprland.lua.template` → `~/.cache/deathknell/hyprland.lua`, loaded
  by `~/.config/hypr/deathknell/core.lua`. It supplies the 2px window borders
  (a primary→tertiary gradient for the active window, muted outline for
  inactive), group borders, shadow colour and background colour. The script
  runs `hyprctl reload config-only` after writing the palette so borders update
  live without reloading monitors.
- `matugen/fuzzel.ini.template` → `~/.config/fuzzel/deathknell.ini`. The script
  creates `~/.config/fuzzel/fuzzel.ini` the first time with a single
  `include=~/.config/fuzzel/deathknell.ini`, so fuzzel inherits the bar's
  capsule look: 14px radius, 2px outline-variant border, matugen surfaces and a
  primary-container selection.
- `matugen/gtk.css.template` → `~/.config/gtk-3.0/deathknell.css` and
  `~/.config/gtk-4.0/deathknell.css`, defining the libadwaita/adw-gtk3 and
  classic GTK named colours from the same palette, plus rounded popovers/menus.
  The script points both `gtk.css` files at the generated stylesheet (replacing
  an older theme import when present and backing the old file up).
- `matugen/dolphin.colors.template` → `~/.local/share/color-schemes/Deathknell.colors`
  and alternating `DeathknellA/B.colors` slots, then applies the active slot
  through `plasma-apply-colorscheme` (falling back to writing `kdeglobals` and
  D-Bus notifications). With `QT_QPA_PLATFORMTHEME=kde`, Dolphin and other KDE
  apps follow the wallpaper palette; alternating the slot name makes already
  open windows repaint on each change.
- `matugen/btop.theme.template` → `~/.config/btop/themes/deathknell.theme`, and
  `color_theme = "deathknell.theme"` is written into `~/.config/btop/btop.conf`
  without touching the rest of the file.
- `matugen/helium-policy.json.template` → `~/.config/deathknell/helium-policy.json`,
  a Chromium managed policy setting `BrowserThemeColor` from the wallpaper's
  background/surface colour (Chromium expands that seed into its own Material
  palette, so a dark muted seed keeps the browser chrome in line with the
  shell; passing the bright accent colour makes it far too saturated). Helium
  has no native `userChrome.css` support (it is Chromium-based), so the policy
  is what actually themes its chrome. Run `scripts/install-helium-policy.sh`
  once (asks for your sudo password) to install a root-owned helper and
  sudoers rule that copies this policy into
  `/etc/chromium/policies/managed/deathknell.json`; later wallpaper changes
  update it and refresh Helium automatically.
- `matugen/helium.userChrome.css.template` → `chrome/userChrome.css` in each
  Helium profile (`Default`, `Profile 1`, …), exporting the same palette as CSS
  custom properties for CSS loaders that expect that path. Chromium ignores
  this file on its own.
- `matugen/nvim-colorscheme.lua.template` → `~/.config/nvim/colors/deathknell.lua`,
  a full Neovim colorscheme for the current palette (editor UI, syntax,
  treesitter, diagnostics/LSP, LazyVim, Snacks, Noice, Trouble, WhichKey,
  blink.cmp, bufferline, gitsigns and more), with terminal ANSI colours
  matching kitty. The script also installs `nvim/deathknell.lua` to
  `~/.config/nvim/lua/plugins/deathknell.lua`, which selects it in LazyVim
  (falling back to tokyonight if no palette has been generated yet) and
  watches the colorscheme file so already-open Neovim sessions reload the new
  theme when the wallpaper changes. If you manage `~/.config/nvim` yourself,
  copy that spec or set `LazyVim` `opts.colorscheme = "deathknell"`.

These files are rewritten on every wallpaper change, so hand edits are
overwritten; keep customisations in the templates instead. When iOS UI mode is
on, matugen is invoked with `scheme-monochrome` and the generated files are
post-processed to pure grayscale, regardless of the dark/light theme mode.

### Neovim VS Code-style keymaps

`~/.config/nvim/lua/config/keymaps.lua` layers common VS Code shortcuts on top
of LazyVim. They apply in normal and visual modes; insert mode keeps Vim's
editing keys such as `Ctrl+W` and `Ctrl+U` (`Ctrl+S` works in both modes).
LazyVim's leader mappings remain available, and modifier chords rely on
kitty's keyboard protocol (kitty is the default deathknell terminal).

| Shortcut | Action |
| --- | --- |
| `Ctrl+P` / `Ctrl+O` | Quick open file |
| `Ctrl+Shift+P` / `F1` | Command palette |
| `Ctrl+Shift+F` / `Ctrl+Shift+H` | Search / replace in files |
| `Ctrl+Shift+O` / `Ctrl+T` | Go to symbol in editor / workspace |
| `Ctrl+B` / `Ctrl+Shift+E` | Toggle explorer |
| `Ctrl+Shift+G` / `Ctrl+Shift+M` | Source control / problems |
| `Ctrl+S` / `Ctrl+Shift+S` | Save / save as |
| `Ctrl+W` | Close editor |
| `Ctrl+\` | Split editor right |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next / previous editor |
| `Ctrl+F` / `Ctrl+H` / `Ctrl+G` | Find / replace / go to line |
| `Ctrl+Z` / `Ctrl+Y` / `Ctrl+Shift+Z` | Undo / redo / redo |
| `Ctrl+A` / `Ctrl+L` | Select all / select line |
| `Ctrl+Shift+K` / `Ctrl+X` | Delete line / cut line or selection |
| `Ctrl+Enter` / `Ctrl+Shift+Enter` | Insert line below / above |
| `Alt+Up` / `Alt+Down` | Move line up / down |
| `Shift+Alt+Up` / `Shift+Alt+Down` | Duplicate line up / down |
| `Ctrl+/` / `Alt+Z` / `Shift+Alt+F` | Comment / word wrap / format document |
| `` Ctrl+` `` / `Ctrl+J` | Toggle terminal panel |
| `F2` / `F12` / `Shift+F12` | Rename symbol / definition / references |
| `Ctrl+.` / `F8` / `Shift+F8` | Quick fix / next / previous problem |
| `Ctrl+Shift+Space` | Parameter hints |
| `Alt+Left` / `Alt+Right` | Go back / forward |
| `Alt+H` / `Alt+J` / `Alt+K` / `Alt+L` | Move between windows |
| `Ctrl+Left` / `Ctrl+Right` | Word navigation |
| `Ctrl+Up` / `Ctrl+Down` / `Ctrl+Home` / `Ctrl+End` | Scroll / top / bottom |
| `Ctrl+K Ctrl+J` / `Ctrl+K Ctrl+0` | Unfold all / fold all |
| `Ctrl+K Z` | Zen mode |

`Ctrl+W` now closes the editor like VS Code, so window navigation moved to
`Alt+H/J/K/L`; splits are `Ctrl+\` and LazyVim's `leader -` / `leader |`.
`Ctrl+K` is a chord prefix in the same style as VS Code.

`~/Pictures/Wallpapers/default-wallpaper.png` is preferred on first launch if
no wallpaper is configured. If awww is already displaying something, the shell
adopts that image instead of changing it.

## CLI

Everything goes through Quickshell IPC:

```sh
deathknell start | stop | restart | status | reload | quit

deathknell bar toggle|show|hide|status
deathknell bar style hyperos|caelestia|toggle
deathknell settings toggle|show|hide|open|close
deathknell notifications toggle|open|close
deathknell notifications clear|dismiss <key>|dnd [on|off|toggle]|status
deathknell notifications send <summary> [body]
deathknell tray items|count|activate <id>
deathknell launcher toggle|open|close|status
deathknell quicktiles toggle|open|close|status

deathknell wallpaper list
deathknell wallpaper set 3
deathknell wallpaper set ~/Pictures/Wallpapers/foo.png
deathknell wallpaper next|prev|random|current
deathknell wallpaper dir ~/Pictures/Wallpapers
deathknell wallpaper tool auto|awww|hyprpaper|swaybg
deathknell wallpaper matugen on|off|toggle
deathknell wallpaper adjust [path]
deathknell wallpaper crop 0.3 -0.4
deathknell wallpaper uncrop

deathknell audio status
deathknell audio volume 45
deathknell audio volume +5
deathknell audio up 10
deathknell audio mute

deathknell media status|toggle|next|previous

deathknell recording start screen
deathknell recording start region audio
deathknell recording toggle screen
deathknell recording stop
deathknell recording screenshot full|region

deathknell config get bar.height
deathknell config set wallpaper.directory '~/Pictures/Wallpapers'
deathknell config list
deathknell config edit

deathknell theme dark|light|toggle|status
deathknell theme ios on|off|toggle
deathknell ipc <target> <function> [args…]
```

`status` commands print JSON, so they compose with `jq`:

```sh
deathknell audio status | jq -r .volume
```

## Configuration

`~/.config/deathknell/config.json`:

```json
{
  "bar": {
    "height": 40,
    "margin": 8,
    "style": "hyperos",
    "showMedia": true,
    "showTitle": true,
    "showTray": true,
    "showNotifications": true,
    "clock12h": true
  },
  "wallpaper": {
    "directory": "~/Pictures/Wallpapers",
    "tool": "auto",
    "current": "",
    "restoreOnStart": true,
    "matugen": true,
    "crops": {}
  },
  "theme": {
    "mode": "dark",
    "type": "scheme-tonal-spot",
    "prefer": "saturation"
  },
  "ui": {
    "scale": 1.0,
    "ios": false
  },
  "audio": { "step": 5 },
  "recording": {
    "directory": "~/Videos/Recordings",
    "screenshots": "~/Pictures/Screenshots",
    "audio": false,
    "framerate": 60
  },
  "notifications": {
    "dnd": false,
    "toastTimeout": 5,
    "maxHistory": 40
  }
}
```

The settings overlay edits the common values. `config set` accepts dotted keys;
booleans and numbers are coerced automatically.

## Hyprland layer rules

The live config already keeps the shell's surfaces still and blurs behind the
picker/settings overlays. If you are starting from scratch:

```lua
hl.layer_rule({ name = "deathknell-no-anim", match = { namespace = "^deathknell-" }, no_anim = true })
hl.layer_rule({ name = "deathknell-overlay-blur", match = { namespace = "^deathknell-(wallpaper|settings|launcher|quicktiles|caelestia-bar)$" }, blur = true, blur_popups = true, ignore_alpha = 0.35 })
hl.layer_rule({ name = "deathknell-bar", blur = true })
```

(Use the equivalent `layerrule = blur, deathknell-bar` form in
`hyprland.conf`.)

## Cursor theme

The pointer uses **Bibata-Modern-Ice** at 24 px. It is installed under
`~/.local/share/icons/Bibata-Modern-Ice` (linked from `~/.icons` for KDE/Plasma
lookup), selected in `~/.config/hypr/hyprland/variables.lua`
(`cursorTheme` / `cursorSize`), exported through `XCURSOR_THEME` /
`XCURSOR_SIZE` in `~/.config/hypr/custom/env.lua`, and applied to GTK/Plasma
with `gsettings` / `plasma-apply-cursortheme`. Apply it to the running session
with:

```sh
hyprctl setcursor Bibata-Modern-Ice 24
```

## Cursor motion blur

The compositor can draw afterimage motion blur for the pointer with the
[hyprland-pointer-blur](https://github.com/OmarHesham2356/hyprland-pointer-blur)
plugin (built for Hyprland 0.57.2). It is installed under
`~/.local/share/deathknell/plugins/pointer-blur/` and loaded at login from
`~/.config/hypr/deathknell/lifecycle.lua`.

```sh
hyprctl plugin load "$HOME/.local/share/deathknell/plugins/pointer-blur/pointer-blur.so"
hyprctl plugin unload "$HOME/.local/share/deathknell/plugins/pointer-blur/pointer-blur.so"
```

The plugin reads `HYPR_POINTER_BLUR_TRAIL_MS` (default `32`),
`HYPR_POINTER_BLUR_OPACITY` (default `0.55`) and
`HYPR_POINTER_BLUR_HIDE_SPEED` (default `2400`, `0` disables hiding the real
cursor) at load time. Those variables come from Hyprland's environment, so set
them before the compositor starts, then unload and reload the plugin. Rebuild
it with `make` in that directory after a Hyprland upgrade.

## Requirements

- `quickshell` (0.3+), Qt 6, a Nerd Font (`JetBrainsMono Nerd Font` is used for icons)
- one of `awww`, `hyprpaper`, `swaybg`
- `matugen` for wallpaper-derived colours
- `imagemagick` (`magick`) for wallpaper framing/cropping
- `wpctl` (PipeWire/WirePlumber) for volume
- `grim` + `slurp` for screenshots, `wf-recorder` for recording
- `jq` is optional and used to prettify CLI JSON
