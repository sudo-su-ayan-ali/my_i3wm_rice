# i3wm Ricing Setup — Full Documentation

A complete, in-depth record of the i3 window manager rice built on Debian 13 /
Parrot Security (X11): what was installed, every config file, every script,
the dynamic pywal theming pipeline, all keybindings, the bugs hit along the
way and how they were fixed, and the two remaining known issues that were
fixed as part of writing this document.

---

## Table of Contents

1. [Overview](#overview)
2. [System Requirements](#system-requirements)
3. [Package Installation](#package-installation)
4. [Fonts and GTK Theme](#fonts-and-gtk-theme)
5. [pywal — Dynamic Color Engine](#pywal--dynamic-color-engine)
6. [i3 Window Manager Configuration](#i3-window-manager-configuration)
7. [Polybar (Status Bar)](#polybar-status-bar)
8. [Rofi (Application Launcher)](#rofi-application-launcher)
9. [Alacritty (Terminal)](#alacritty-terminal)
10. [Picom (Compositor)](#picom-compositor)
11. [Dunst (Notifications)](#dunst-notifications)
12. [Helper Scripts](#helper-scripts)
13. [pywal Templates — The Theming Pipeline](#pywal-templates--the-theming-pipeline)
14. [Full Keybinding Reference](#full-keybinding-reference)
15. [Bugs Encountered and Fixes](#bugs-encountered-and-fixes)
16. [Known Issues Found and Fixed While Writing This Doc](#known-issues-found-and-fixed-while-writing-this-doc)
17. [The Installer Script (`setup.sh`)](#the-installer-script-setupsh)
18. [Reproducing This Setup on a New Machine](#reproducing-this-setup-on-a-new-machine)
19. [Troubleshooting](#troubleshooting)

---

## Overview

This rice combines:

- **i3** — tiling window manager, gaps, Catppuccin Mocha–inspired borders
- **polybar** — status bar with workspace indicator, network, volume,
  battery, CPU, memory, disk, Bluetooth, and clock modules
- **rofi** — app launcher / window switcher / power menu, themed to match
  the current wallpaper
- **alacritty** — GPU-accelerated terminal, themed to match the current
  wallpaper
- **picom** — compositor for blur, rounded corners, and shadows
- **dunst** — notification daemon, themed to match the current wallpaper
- **pywal** — generates a color palette from the current wallpaper and
  feeds it into polybar, alacritty, rofi, and dunst via templates
- **flameshot** — screenshot tool (region/full/clipboard)
- **copyq** — clipboard manager
- Assorted helpers: brightness/volume/media keys, power-profile switching,
  idle lock via `xss-lock`, a themed power menu, and a wallpaper-based
  i3lock screen

The whole thing is captured in two files:

- **`rice-i3.sh`** — a working log/record of every live edit made to the
  running system (effectively the "diff history" of the rice).
- **`setup.sh`** — a clean, from-scratch installer meant to reproduce the
  entire environment on a fresh Debian/Parrot install in one run.

Both files are provided alongside this document, already corrected (see
[Known Issues](#known-issues-found-and-fixed-while-writing-this-doc)).

---

## System Requirements

- Debian 13 (trixie) or Parrot Security OS, or any `apt`-based derivative
  (Ubuntu/Mint should mostly work; package names may differ slightly)
- X11 session (this setup is not Wayland-based)
- A normal (non-root) user account with `sudo` access
- Internet access for `apt`, font downloads, and the GTK theme zip

---

## Package Installation

Installed via a single `apt install`:

| Package | Purpose |
|---|---|
| `i3-wm` | The window manager itself |
| `i3lock` | Screen locker |
| `picom` | Compositor (blur, shadows, rounded corners) |
| `rofi` | Launcher / dmenu replacement |
| `feh` | Wallpaper setting (fallback; pywal handles it primarily) |
| `dunst` | Notification daemon |
| `flameshot` | Screenshots |
| `polybar` | Status bar |
| `alacritty` | Terminal emulator |
| `lxappearance` | GTK theme switcher GUI |
| `polkitd`, `pkexec` | Privilege escalation for GUI apps |
| `network-manager`, `network-manager-gnome` | Networking + `nm-applet` tray icon |
| `brightnessctl` | Backlight control |
| `xclip` | Clipboard CLI |
| `maim` | Screenshot backend (used for debugging screenshots too) |
| `xdotool`, `wmctrl` | Window scripting/automation |
| `arandr` | GUI for `xrandr` (multi-monitor layout) |
| `pavucontrol` | PulseAudio GUI mixer |
| `playerctl` | Media key control (MPRIS) |
| `thunar` | File manager |
| `papirus-icon-theme` | Icon set used by rofi |
| `pamixer` | CLI volume control (used by the polybar volume script) |
| `copyq` | Clipboard manager |
| `xss-lock` | Ties screen locking to X's screensaver/idle signal |
| `redshift` | Night-light / blue-light filter |
| `numlockx` | Enables Num Lock at session start |
| `unclutter-xfixes` | Hides mouse cursor when idle |
| `unzip`, `wget`, `tar`, `xz-utils` | Archive/download utilities |
| `fonts-font-awesome` | Icon font fallback |
| `bluez` | Bluetooth stack (needed for `bluetoothctl`) |
| `git` | Version control |
| `python3-venv`, `python3-pip` | For the pywal virtualenv |
| `imagemagick` | Provides `convert`, used to turn JPG wallpapers into PNG for i3lock |

> **Note:** `imagemagick` was added after discovering i3lock cannot load
> JPEG backgrounds (see [Bugs Encountered](#bugs-encountered-and-fixes)).

---

## Fonts and GTK Theme

### JetBrainsMono Nerd Font

Downloaded from the Nerd Fonts GitHub releases, extracted to
`~/.local/share/fonts/JetBrainsMono/`, then `fc-cache -fv` refreshes the
font cache. This font is used everywhere — i3 window titles, polybar,
rofi, alacritty — because it bundles the glyph icons (nerd font symbols)
used throughout the bar and launcher (Wi-Fi icon, battery icon, folder
icon in rofi, etc.).

### Catppuccin Mocha GTK Theme

Downloaded from the `catppuccin/gtk` GitHub releases
(`catppuccin-mocha-blue-standard+default.zip`), unzipped into `~/.themes/`.
Two copies are placed — a standard-DPI and an xhdpi variant — so the theme
looks correct regardless of scaling. Apply/tweak via `lxappearance`.

---

## pywal — Dynamic Color Engine

**pywal** is the backbone of the "everything matches the wallpaper" effect.
It is installed into an isolated virtualenv
(`~/.local/pywal-venv`) rather than system-wide, with a symlink at
`~/.local/bin/wal` so it's on `PATH` without touching system Python
packages — this avoids conflicts with Debian's externally-managed Python
environment.

When run as `wal -i <image>`, pywal:

1. Extracts a 16-color palette from the image.
2. Writes that palette to cache files under `~/.cache/wal/` (e.g.
   `colors-alacritty.toml`, plus generic `colors` files).
3. Renders any **user-supplied templates** found in
   `~/.config/wal/templates/` by substituting `{background}`,
   `{foreground}`, `{color0}`–`{color15}` placeholders, and writes the
   result to the matching filename under `~/.cache/wal/`.
4. Optionally sets the X background via `feh`/`nitrogen` internals.

This project supplies four custom templates (detailed in
[pywal Templates](#pywal-templates--the-theming-pipeline)) so that
polybar, alacritty, rofi, and dunst all pick up the same palette
automatically every time the wallpaper changes.

---

## i3 Window Manager Configuration

File: `~/.config/i3/config`

### Layout and Appearance

- `$mod` is set to `Mod4` (the Super/Windows key).
- Font: `JetBrainsMono Nerd Font 10`.
- Gaps: `gaps inner 12`, `gaps outer 8`, with `smart_borders on`.
- All windows get a `4px` pixel border.
- Color scheme (Catppuccin Mocha–derived):
  - Background: `#1e1e2e`
  - Foreground: `#cdd6f4`
  - Accent (focused border/title): `#89b4fa`
  - Urgent: `#f38ba8`
  - Unfocused container border/text: `#45475a`
- 10 workspaces (`1`–`10`), with `workspace_auto_back_and_forth yes` so
  `$mod+Tab` toggles between the last two used workspaces.
- A scratchpad is wired to `$mod+minus` (show) and `$mod+Shift+minus`
  (send to scratchpad).
- A custom `resize` mode (`$mod+r`) rebinds `j/k/l/;` (and arrow keys) to
  shrink/grow width/height, matching the same directional keys used for
  window focus/movement elsewhere in the config.

### Startup (`exec` / `exec_always`)

On i3 startup/reload, the following are launched automatically:

```
exec_always --no-startup-id picom -b
exec --no-startup-id dunst
exec --no-startup-id numlockx
exec --no-startup-id copyq --start-server
exec --no-startup-id unclutter
exec --no-startup-id nm-applet
exec --no-startup-id flameshot
exec --no-startup-id xset s 600 10
exec --no-startup-id xset dpms 900 1200 1800
exec --no-startup-id xss-lock -- i3lock -c 1e1e2e
exec_always --no-startup-id ~/.config/i3/scripts/wallpaper.sh
exec_always --no-startup-id $HOME/.config/polybar/launch.sh
```

Notes on this block:

- `picom -b` and the wallpaper/polybar launchers use `exec_always` so they
  restart cleanly on `$mod+Shift+r` (i3 config reload) instead of piling up
  duplicate processes — everything else uses plain `exec` since it should
  only start once per X session.
- `xset s 600 10` arms the X screensaver after 600s idle; `xset dpms 900
  1200 1800` staggers monitor standby/suspend/off. `xss-lock` listens for
  the screensaver activation and calls `i3lock` at that point, which is
  what actually locks the screen on idle (separately from the manual
  `$mod+Control+l` binding).

---

## Polybar (Status Bar)

Files: `~/.config/polybar/config.ini`, `~/.config/polybar/launch.sh`,
plus two module scripts.

### `launch.sh`

Debian's polybar build only has one `bar/main` definition but multiple
physical monitors are possible, so the launcher iterates every connected
output from `xrandr --query` and spawns one polybar instance per monitor,
each logging to its own file under `$XDG_RUNTIME_DIR` for easier
debugging:

```bash
for m in $(xrandr --query | grep ' connected' | cut -d' ' -f1); do
  MONITOR=$m polybar --reload --config="$HOME/.config/polybar/config.ini" main \
    >"$XDG_RUNTIME_DIR/polybar-$m.log" 2>&1 &
done
```

### Modules (left to right)

- **`i3`** — workspace list, colored per state (focused = blue background,
  urgent = red background, visible-but-unfocused = gray text).
- **`wlan`** — SSID + signal strength, only rendered when connected.
- **`eth`** — wired IP, only rendered when connected.
- **`volume`** — custom script polling `pamixer` every 2 seconds.
- **`battery`** — auto-detects the battery (`BAT0`/etc.) and AC adapter
  name at install time by scanning `/sys/class/power_supply`, so the
  script works across different laptop models without manual editing.
- **`cpu`** / **`memory`** / **`fs`** — built-in polybar internal modules.
- **`bluetooth`** — custom script (see below); Debian's packaged polybar
  binary is compiled *without* native Bluetooth module support
  (`polybar --version` shows no `+bluetooth` feature flag), so a
  `custom/script` module polling `bluetoothctl` is used instead of
  `internal/bluetooth`.
- **`date`** — day/date on one line, `HH:MM` clock beside it.
- A system tray is enabled on the right (`tray-position = right`) for
  `nm-applet` and similar tray icons.

### Colors

`config.ini` includes `~/.cache/wal/colors-polybar` at the top
(`include-file = ~/.cache/wal/colors-polybar`), which is generated fresh
by pywal every time the wallpaper changes — this is what makes the bar's
colors follow the desktop palette. A static `[colors]` block at the bottom
of `config.ini` acts as a fallback/default before pywal has run for the
first time.

---

## Rofi (Application Launcher)

File: `~/.config/rofi/config.rasi`

### Modes

`drun` (application launcher), `run` (raw command launcher), and `window`
(window switcher) are all enabled via the mode-switcher pill buttons at
the top of the launcher, each with a custom display label and a nerd-font
icon (`" Apps"`, `" Cmd"`, `" Windows"`).

### Visual Design

- Centered, `44em` wide floating window, `12px` border radius, real
  transparency (`background-color: rgba(30, 30, 46, 97%)`), `2px` accent
  border.
- Papirus icon theme for app icons (`show-icons: true`).
- Input bar has its own rounded sub-panel with a placeholder
  (`"Type to search…"`) and a blinking cursor.
- List view shows 9 fixed-height rows with a thin `4px` scrollbar.
- Selection states are color-coded: normal selection uses a subtle
  surface highlight, active windows use green, urgent windows use red.
- Alternating row striping (`element alternate.normal`) at low opacity for
  scanability in long lists.

### Wiring to pywal (important architectural detail)

Rofi's `@theme "path"` directive, when placed *inside* `config.rasi`,
**does not work reliably with a `~`-expanded path** and can cause rofi to
exit immediately with no error (see
[Bugs Encountered](#bugs-encountered-and-fixes)). Because of this, the
`@theme` line was removed entirely from `config.rasi`, and instead the
pywal-generated color file is injected at **launch time** via
`-theme-str "$(cat ~/.cache/wal/colors-rofi.rasi)"` on every rofi
invocation — the app launcher keybind, the run-command keybind, and the
power menu script all pass this flag. `config.rasi` itself references the
color variables (`@base`, `@text`, `@blue`, etc.) that this injected string
defines, so the static file is really a *stylesheet* and the wal-generated
string is the *palette* plugged into it at runtime.

### The "invisible text" bug

Early on, `element-text` inherited no explicit `text-color`, so rows
rendered as dark text on a dark background — visually "no text." This was
fixed by explicitly setting `text-color: @text` on `element-text`, with
overrides for the two states that need dark text instead (`selected.active`
and `selected.urgent`, which have light/colored backgrounds).

---

## Alacritty (Terminal)

File: `~/.config/alacritty/alacritty.toml`

```toml
[general]
import = ["~/.cache/wal/colors-alacritty.toml"]
[font]
size = 11
[font.normal]
family = "JetBrainsMono Nerd Font"
[window]
opacity = 0.92
padding = { x = 8, y = 8 }
```

Two bugs were fixed here:

1. **Deprecated `import` key location** — Alacritty 0.15 moved `import`
   under the `[general]` table; the old bare top-level `import = [...]`
   syntax now prints a deprecation warning. Fixed by nesting it under
   `[general]`.
2. **Static colors overriding the wal import** — an earlier version of
   this config had a hardcoded `[colors]` block *after* the `import` line.
   Since later keys win, this silently defeated the whole point of the
   `import`, and the terminal never re-themed on wallpaper change. The
   fix was simply to delete the static `[colors]` block and let the
   imported `colors-alacritty.toml` (regenerated by pywal on every
   wallpaper change) be the only source of terminal colors.

---

## Picom (Compositor)

File: `~/.config/picom/picom.conf`

```
backend = "glx";
vsync = true;
opacity-rule = [ "95:class_g = 'Alacritty'" ];
blur: { method = "dual_kawase"; strength = 4; }
blur-background-exclude = [ "window_type = 'dock'", "window_type = 'desktop'" ];
rounding = 8;
shadow = true;
shadow-radius = 12;
shadow-offset-x = -8;
shadow-offset-y = -8;
shadow-opacity = 0.5;
```

- `glx` backend for GPU-accelerated blur/shadows.
- Dual-Kawase blur (cheaper than Gaussian, applied behind semi-transparent
  windows like alacritty).
- Blur is explicitly excluded on dock/desktop window types so the polybar
  bar and desktop icons aren't blurred.
- Rounded corners (`8px`) and drop shadows applied globally, offset up-left
  for a soft, consistent light source.

---

## Dunst (Notifications)

File: `~/.config/dunst/dunstrc` (static fallback) and
`~/.config/wal/templates/dunstrc` (pywal template — see next section).

Three urgency levels are configured:

| Urgency | Background | Foreground | Frame | Timeout |
|---|---|---|---|---|
| Low | base | text | gray/muted | 10s |
| Normal | base | text | accent blue | 10s |
| Critical | red | base (inverted) | red | `0` (never auto-dismisses) |

`corner_radius = 8` matches the rounded-corner language used everywhere
else (picom, rofi).

---

## Helper Scripts

All under `~/.config/i3/scripts/` unless noted.

### `wallpaper.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail
dir="$HOME/Pictures/wallpapers"
mapfile -t imgs < <(find "$dir" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) | sort)
(( ${#imgs[@]} > 0 )) || { echo "no wallpapers in $dir"; exit 1; }
img=${imgs[RANDOM % ${#imgs[@]}]}
"$HOME/.local/bin/wal" -i "$img"
pkill -x dunst 2>/dev/null || true
sleep 0.2
setsid -f dunst -conf "$HOME/.cache/wal/dunstrc" >/dev/null 2>&1
```

Picks a random wallpaper, runs pywal against it (which regenerates every
themed cache file), then restarts dunst pointed at the freshly-generated
`dunstrc` so notifications immediately reflect the new palette (dunst
doesn't hot-reload its config otherwise). Bound to `$mod+Ctrl+d` and also
run once via `exec_always` on every i3 startup/reload.

### `powermenu.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail
choice=$(printf 'Lock\nLogout\nSuspend\nReboot\nShutdown\n' | rofi -dmenu -i -p Power -theme-str "$(cat ~/.cache/wal/colors-rofi.rasi 2>/dev/null)")
case $choice in
  Lock) ~/.config/i3/scripts/lock.sh ;;
  Logout) i3-msg exit ;;
  Suspend) systemctl suspend ;;
  Reboot) systemctl reboot ;;
  Shutdown) systemctl poweroff ;;
esac
```

A `rofi -dmenu` prompt themed the same as the launcher (via the same
`-theme-str` injection pattern), bound to `$mod+Shift+x`.

### `lock.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

img=$(find ~/Pictures/wallpapers -maxdepth 1 -type f -iname "*.png" | shuf -n1)
if [[ -z "$img" ]]; then
  img=$(find ~/Pictures/wallpapers -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | shuf -n1)
  if [[ -n "$img" ]]; then
    convert "$img" /tmp/i3lock-bg.png
    img=/tmp/i3lock-bg.png
  fi
fi

if [[ -n "$img" ]]; then
  i3lock -i "$img"
else
  i3lock -c 1e1e2e
fi
```

Picks a random wallpaper and locks the screen with it as the background.
**i3lock only supports PNG backgrounds** — passing it a JPEG fails with
*"does not start with a PNG header."* This script therefore prefers a
native PNG if one exists in the wallpaper folder; if only JPG/JPEG files
are found, it converts one to `/tmp/i3lock-bg.png` with ImageMagick's
`convert` first. If the wallpaper directory is empty or unreadable for any
reason, it falls back to a flat Catppuccin-base color
(`i3lock -c 1e1e2e`) rather than failing outright. Bound to
`$mod+Control+l` and also used by the power menu's `Lock` option.

> This script was pulled out of the i3 config file specifically because
> **i3's config parser cannot handle long inline `sh -c '...'` commands
> with nested quoting** — see
> [Bugs Encountered](#bugs-encountered-and-fixes) for the exact failure.

### `polybar/scripts/volume.sh`

```bash
#!/bin/sh
if pamixer --get-mute | grep -q true; then
  echo ""
else
  echo " $(pamixer --get-volume)%"
fi
```

Shows a muted-speaker icon when muted, otherwise a volume icon + percentage.
Polled every 2 seconds by the polybar `volume` module.

### `polybar/scripts/bluetooth.sh`

```bash
#!/bin/sh
dev=$(bluetoothctl devices Connected | head -1 | cut -d' ' -f3-)
[ -n "$dev" ] && echo " $dev"
```

Shows the name of the first currently-connected Bluetooth device, or
nothing if none is connected. Exists as a workaround because Debian's
polybar package lacks the compiled-in `internal/bluetooth` module.

---

## pywal Templates — The Theming Pipeline

Location: `~/.config/wal/templates/`. Every file here is rendered by
`wal -i <image>` into the matching filename under `~/.cache/wal/`, using
`{background}`, `{foreground}`, `{color0}`–`{color15}` as substitution
placeholders.

### `colors-polybar`

```ini
[colors]
bg = {background}
fg = {foreground}
base = {background}
red = {color1}
green = {color2}
yellow = {color3}
blue = {color4}
gray = {color8}
```

### `colors-alacritty.toml`

```toml
[colors.primary]
background = "{background}"
foreground = "{foreground}"
[colors.normal]
black = "{color0}"
red = "{color1}"
green = "{color2}"
yellow = "{color3}"
blue = "{color4}"
magenta = "{color5}"
cyan = "{color6}"
white = "{color7}"
```

### `colors-rofi.rasi`

```
* {
    base:     {background};
    mantle:   {color0};
    surface0: {color8};
    surface1: {color8};
    overlay:  {color8};
    subtext:  {foreground};
    text:     {foreground};
    blue:     {color4};
    red:      {color1};
    green:    {color2};
}
```

### `dunstrc`

Mirrors the static `dunstrc` structure but with every color value swapped
for a `{placeholder}`, so urgency-level colors also track the wallpaper.

**End-to-end flow:** wallpaper changes → `wallpaper.sh` runs `wal -i` →
pywal renders all four templates into `~/.cache/wal/` → polybar's
`include-file` picks up the new bar colors on its next poll, alacritty
picks up new colors on next terminal open (its `[general].import` points
straight at the cache file), rofi picks up new colors on next launch (via
the `-theme-str "$(cat ...)"` injection), and dunst is force-restarted
immediately by `wallpaper.sh` so notification colors update without
waiting for a new terminal or launcher invocation.

---

## Full Keybinding Reference

| Keybind | Action |
|---|---|
| `$mod+Return` | Open terminal (alacritty) |
| `$mod+q` / `$mod+Shift+q` | Kill focused window |
| `$mod+d` | App launcher (rofi drun, wal-themed) |
| `$mod+p` | Run command (rofi run, wal-themed) |
| `$mod+b` | Open Firefox |
| `$mod+j/k/l/;` or arrow keys | Focus left/down/up/right |
| `$mod+Shift+j/k/l/;` or arrow keys | Move window left/down/up/right |
| `$mod+h` / `$mod+v` | Split horizontal / vertical |
| `$mod+f` | Toggle fullscreen |
| `$mod+s` / `$mod+w` / `$mod+e` | Stacking / tabbed / toggle split layout |
| `$mod+Shift+space` | Toggle floating |
| `$mod+space` | Toggle focus between tiling/floating |
| `$mod+a` | Focus parent container |
| `$mod+1`–`$mod+0` | Switch to workspace 1–10 |
| `$mod+Shift+1`–`$mod+Shift+0` | Move window to workspace 1–10 |
| `$mod+Tab` | Back-and-forth to previous workspace |
| `$mod+minus` / `$mod+Shift+minus` | Show / send-to scratchpad |
| `$mod+Shift+c` | Reload i3 config |
| `$mod+Shift+r` | Restart i3 in place |
| `$mod+Shift+e` | Confirm-and-exit i3 (via `i3-nagbar`) |
| `$mod+r` | Enter resize mode (`j/k/l/;`/arrows to resize, `Return`/`Escape` to exit) |
| `$mod+Control+l` | Lock screen with a random wallpaper background |
| `$mod+Shift+x` | Open themed power menu (Lock/Logout/Suspend/Reboot/Shutdown) |
| `$mod+Ctrl+w` | Open NetworkManager connection editor |
| `$mod+Ctrl+v` | Toggle CopyQ clipboard manager |
| `$mod+Ctrl+n` | Toggle redshift (night light) |
| `$mod+Ctrl+d` | Roll a new random wallpaper + retheme everything |
| `Print` | Flameshot region-select screenshot |
| `Shift+Print` | Full-screen screenshot → saved + copied to clipboard |
| `Control+Print` | Full-screen screenshot → clipboard only |
| `$mod+Print` | Flameshot launcher |
| `XF86MonBrightness{Down,Up}` / `$mod+F5` / `$mod+F6` | Brightness -5% / +5% |
| `XF86Audio{Lower,Raise}Volume` / `$mod+F11` / `$mod+F12` / `$mod+equal` | Volume -5% / +5% |
| `XF86AudioMute` / `$mod+Shift+m` | Toggle mute |
| `XF86AudioMicMute` | Toggle mic mute |
| `XF86AudioPlay` / `Next` / `Prev` | Media playback control |
| `$mod+F1` / `F2` / `F3` | Power profile: performance / balanced / power-saver |
| `$mod+F4` | Show current power profile via notification |

---

## Bugs Encountered and Fixes

This is a chronological record of every real bug hit while building this
rice, in the order they came up.

### 1. Polybar Bluetooth module silently missing

**Symptom:** the `internal/bluetooth` module type produced no output and
no error.
**Cause:** Debian's packaged `polybar` binary is compiled without the
`+bluetooth` feature (confirmed via `polybar --version`).
**Fix:** replaced with a `custom/script` module
(`polybar/scripts/bluetooth.sh`) polling `bluetoothctl devices Connected`
every 5 seconds.

### 2. Polybar tray stacking warning

**Symptom:** `polybar|error: tray: Failed to put tray above 0x0800001 in
the stack (XCB_MATCH (8))` in the log.
**Cause/resolution:** a known, cosmetic race between the polybar tray and
`nm-applet` initialization order — does not affect functionality (the bar
and tray both work). Left as-is; not something to "fix" further.

### 3. `%{F${colors.blue}}` invalid color spam in polybar

**Symptom:** polybar log spammed "Invalid color" errors for the wifi/eth
labels.
**Cause:** polybar's format-tag syntax (`%{F...}`) does **not** expand
`${colors.X}` config references inside it — those only expand in plain
`label =` value assignments, not inside inline formatting tags.
**Fix:** removed the explicit color tags from the wifi/eth labels and let
them inherit the module's/bar's default foreground color instead.

### 4. Alacritty `import` deprecation warning

**Symptom:** "import has been deprecated; use general.import" warning on
every new terminal.
**Cause:** Alacritty 0.15 moved the `import` key under a `[general]`
table.
**Fix:** nested `import = [...]` under `[general]` in `alacritty.toml`.

### 5. Rofi `element-text` invisible (dark-on-dark)

**Symptom:** after the initial Catppuccin re-theme, rofi rendered but app
names were unreadable — same-color text on background.
**Cause:** `element-text` did not inherit a `text-color` from its parent
`element` widget by default.
**Fix:** explicitly set `text-color: @text` on `element-text`, with
`selected.active`/`selected.urgent` overridden to `@base` (dark) since
those rows have light/colored backgrounds.

### 6. Alacritty and rofi not following wallpaper theme changes

**Symptom:** after wiring up pywal for the bar, alacritty and rofi colors
stayed static regardless of wallpaper.
**Cause (alacritty):** a legacy static `[colors]` block in
`alacritty.toml`, placed after the `import`, was overriding the imported
wal colors (later keys win).
**Cause (rofi):** rofi had never been wired to pywal at all — no template
existed, and `config.rasi` used hardcoded hex colors throughout.
**Fix:** deleted alacritty's static `[colors]` block entirely; created a
`colors-rofi.rasi` pywal template and rewrote `config.rasi` to reference
`@base`/`@text`/`@blue`/etc. variables instead of literal hex values.

### 7. `@theme "path.rasi"` inside `config.rasi` makes rofi exit silently

**Symptom:** after adding `@theme "~/.cache/wal/colors-rofi.rasi"` as the
first line of `config.rasi`, rofi would launch and then immediately exit
with no visible window and no error text (confirmed via `timeout ... rofi
...; echo exit=$?` returning a timeout code, meaning it hung/exited
oddly depending on invocation).
**Fix:** removed the `@theme` directive from the static file entirely.
Instead, the palette is injected at **launch time** using
`-theme-str "$(cat ~/.cache/wal/colors-rofi.rasi)"` on every rofi call
(drun keybind, run keybind, and the power menu script).

### 8. `dunstrc` restructured for pywal support

To let dunst also follow the wallpaper palette, the static
`~/.config/dunst/dunstrc` was kept as a fallback, and a parallel
`~/.config/wal/templates/dunstrc` template was added. `wallpaper.sh` was
extended to `pkill -x dunst` and restart it with
`-conf ~/.cache/wal/dunstrc` (the freshly pywal-rendered version) every
time the wallpaper changes, since dunst doesn't hot-reload config changes
on its own.

### 9. `powermenu.sh` missing from disk

**Symptom:** the power-menu keybind pointed at a script that no longer
existed on the live filesystem (likely lost across a prior config sync).
**Fix:** recreated `~/.config/i3/scripts/powermenu.sh` from scratch, with
the rofi call using the same `-theme-str` wal-injection pattern as the
launcher keybinds.

### 10. i3lock can't load JPEG wallpapers

**Symptom:** `File "..." does not start with a PNG header. i3lock
currently only supports loading PNG files.`
**Cause:** i3lock's `-i` flag only accepts PNG images; most of the
wallpaper collection was `.jpg`.
**Fix:** added `imagemagick` to the package list (for the `convert`
binary) and had the lock logic prefer an existing PNG in the wallpapers
folder, falling back to converting a random JPG to
`/tmp/i3lock-bg.png` on the fly if no PNG is available.

### 11. Long inline `sh -c '...'` lock command breaks i3's config parser

**Symptom:** on `$mod+Shift+c` (i3 config reload), the following appeared
in the i3 log:

```
ERROR: Received ConfigureNotify for unknown window 0x01000000
ERROR: Expected one of these tokens: 'class', 'instance', 'window_role', ...
ERROR: Your command: exec --no-startup-id sh -c 'img=$(find ~/Pictures/wallpapers ... i3lock -i "$img"'
```

**Cause:** i3's config file parser has trouble reliably tokenizing very
long `exec` lines containing nested single/double quotes and escaped
parentheses (the `\( -iname ... -o -iname ... \)` inside the `find`
command, itself inside a single-quoted `sh -c '...'`, itself inside an
i3 `bindsym ... exec --no-startup-id ...` line). The practical takeaway:
**keep i3 `exec`/`bindsym` command lines short — anything non-trivial
belongs in its own script file.**
**Fix:** extracted the entire lock logic into a standalone
`~/.config/i3/scripts/lock.sh` (shown in full under
[Helper Scripts](#helper-scripts)), and pointed both the direct keybind
(`$mod+Control+l`) and the power menu's `Lock` case at that script instead
of inlining the logic. Validated afterward with `i3 -C -c
~/.config/i3/config`, which returned clean.

---

## Known Issues Found and Fixed While Writing This Doc

While assembling this documentation from the working session and the two
uploaded scripts (`rice-i3.sh` and `setup.sh`), two additional problems
were found that had **not actually been resolved** despite earlier
messages in the session stating the lock fix was "done." Both are fixed
in the copies of `rice-i3.sh` and `setup.sh` provided alongside this
document.

### A. `rice-i3.sh`: wallpaper-lock feature never actually landed

The live-edit history showed `$mod+Control+l` being changed from
`i3lock -c 1e1e2e` to the long inline `sh -c '...'` command, and then
later that inline command being replaced by a call to `lock.sh`. However,
in the actual `rice-i3.sh` file, **both the keybind and the power menu's
`Lock` case still read `i3lock -c 1e1e2e`** — the wallpaper-based lock
logic was fixed in `~/.config/i3/config` live on the running system (per
the transcript) but that fix was never copied into `rice-i3.sh` itself.

**Fixed:** `rice-i3.sh` now generates `~/.config/i3/scripts/lock.sh` (same
PNG-preferred / JPG-converted-with-ImageMagick / flat-color-fallback logic
described above), and both the `$mod+Control+l` keybind and the power
menu's `Lock)` case call it.

### B. `setup.sh`: Lock case still had the parser-breaking inline command

`setup.sh`'s i3 config heredoc and its `powermenu.sh` heredoc both still
contained **the exact long inline `sh -c '...'` command that is documented
above (bug #11) as breaking i3's config parser.** Since `setup.sh` is the
fresh-install script, running it as-is on a new machine would have
reproduced the `ConfigureNotify for unknown window` / parser-token errors
on first `i3 -C` validation or first config reload.

**Fixed:** `setup.sh` now also generates a standalone
`~/.config/i3/scripts/lock.sh` heredoc (inserted right after
`powermenu.sh`'s heredoc), and both the keybind and the power menu's
`Lock)` case were updated to call it instead of the inline command.
`imagemagick` was already correctly present in `setup.sh`'s `apt install`
list, so no package changes were needed — only the two heredocs.

Both files were re-validated after the fix:

```
$ bash -n rice-i3.sh && echo OK   # OK
$ bash -n setup.sh && echo OK     # OK
```

(Note: `bash -n` only checks the *outer* installer script's own shell
syntax — it does not validate the i3 config text embedded inside the
heredoc. A full `i3 -C -c <(embedded config)` check would require a
running X/i3 environment, which was not available in the environment used
to prepare this documentation. The fix mirrors, line-for-line, the
`lock.sh` extraction that was already confirmed working via `i3 -C` on
the live system per the transcript, so it should validate cleanly, but
re-running `i3 -C -c ~/.config/i3/config` after `setup.sh` on the target
machine is the way to be certain.)

---

## The Installer Script (`setup.sh`)

`setup.sh` is a single, idempotent-ish bash script intended to reproduce
this entire environment on a fresh Debian/Parrot install. High-level
structure:

1. **Guardrails** — refuses to run as root; requires `apt`.
2. **Backup** — copies any pre-existing configs
   (`i3/config`, `polybar/config.ini`, `rofi/config.rasi`,
   `alacritty/alacritty.toml`, `picom/picom.conf`, `dunst/dunstrc`) into a
   timestamped `~/.config/rice-backup-<timestamp>/` directory before
   overwriting anything.
3. **`apt install`** — the full package list from
   [Package Installation](#package-installation).
4. **Font install** — downloads and extracts JetBrainsMono Nerd Font.
5. **GTK theme install** — downloads and extracts Catppuccin Mocha.
6. **pywal install** — creates the isolated virtualenv and symlink.
7. **Directory scaffolding** — creates every `~/.config/<app>` directory
   and `~/Pictures/{Screenshots,wallpapers}` up front.
8. **Battery/adapter auto-detection** — scans
   `/sys/class/power_supply` for a `BAT*` and `AC`/`ADP`/`ACAD`-prefixed
   entry so the polybar battery module works without manual editing on
   different hardware.
9. **Config generation** — writes every config file and script via
   heredocs, in this order: `i3/config`, `powermenu.sh`, `lock.sh`,
   `wallpaper.sh`, `polybar/launch.sh`, `polybar/scripts/volume.sh`,
   `polybar/scripts/bluetooth.sh`, `polybar/config.ini`,
   `rofi/config.rasi`, `alacritty/alacritty.toml`, `picom/picom.conf`,
   `dunst/dunstrc`, and all four pywal templates.
10. **Validation** — runs `i3 -C -c ~/.config/i3/config` to confirm the
    generated i3 config parses cleanly before finishing.
11. **First-run theming** — if any wallpaper exists in
    `~/Pictures/wallpapers`, runs `wal -i` once immediately so the palette
    is generated even before the first i3 login.
12. **Summary printout** — prints the backup location and a condensed
    keybinding cheat-sheet.

---

## Reproducing This Setup on a New Machine

```bash
# 1. Get the repo / files onto the new machine
cd ~/Documents/git_repos/my_i3wm-ricing   # or wherever setup.sh lives

# 2. Add wallpapers BEFORE running, so the first-run theming step has
#    something to work with (PNG preferred, since i3lock only reads PNG)
mkdir -p ~/Pictures/wallpapers
cp /path/to/your/wallpapers/*.{png,jpg,jpeg} ~/Pictures/wallpapers/ 2>/dev/null

# 3. Run the installer (NOT as root — it calls sudo internally for apt)
chmod +x setup.sh
./setup.sh

# 4. Log out, select "i3" at the display manager's session picker, log back in
```

After logging back in:

- `Super+Ctrl+d` — roll a new random wallpaper and re-theme everything
- `Super+d` — confirm the launcher looks correct and matches the palette
- `Super+Ctrl+l` — confirm the lock screen shows a wallpaper background,
  not a plain color
- Open a new terminal — confirm alacritty picked up the palette

### Caveats on other machines / distros

- Package names differ on non-Debian distros (e.g., Arch uses different
  names for several of these packages; pywal there is best installed via
  `pipx` or the AUR rather than this script's venv approach).
- Multi-monitor output names (`eDP-1`, `HDMI-1`, etc.) are auto-detected
  by `polybar/launch.sh` via `xrandr`, so no manual edits should be
  needed there.
- i3's window borders are **static** blue (`#89b4fa`) and do **not**
  follow the wallpaper palette — dynamically theming i3 borders would
  require regenerating and reloading `i3/config` itself on every
  wallpaper change (i3 does not support external color variables the way
  polybar/rofi do), which this setup does not attempt.

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Polybar shows no Bluetooth text ever, even when connected | `bluetoothctl` not finding the device, or `bluez`/`bluetooth.service` not running | `systemctl status bluetooth`; `bluetoothctl devices Connected` manually to test the script's exact command |
| Rofi launches with no window / exits instantly | An `@theme "..."` line reintroduced into `config.rasi` | Remove any `@theme` directive from the static file; theming must come from `-theme-str` at launch, not from inside `config.rasi` |
| Rofi text unreadable again after an edit | `element-text` lost its explicit `text-color` | Re-add `text-color: @text;` to the `element-text` block |
| Terminal colors don't change after `Super+Ctrl+d` | A static `[colors]` block was reintroduced in `alacritty.toml` after the `[general].import` line | Remove any hardcoded `[colors.*]` tables; only the imported wal file should define colors |
| i3lock shows a plain color instead of a wallpaper | No PNG or JPG/JPEG found in `~/Pictures/wallpapers`, or `imagemagick` isn't installed | Confirm images exist in that folder and `which convert` succeeds |
| i3 config reload throws `ConfigureNotify for unknown window` or parser token errors | A long/complex command was inlined directly into a `bindsym ... exec` line | Move the command into its own script under `~/.config/i3/scripts/` and call the script instead |
| Notifications don't match the new wallpaper palette | Dunst wasn't restarted after `wal -i` ran | Confirm `wallpaper.sh` still contains the `pkill -x dunst` + `setsid -f dunst -conf ~/.cache/wal/dunstrc` lines |
| Polybar doesn't reappear after a monitor is unplugged/replugged | `launch.sh` needs to re-run to re-detect `xrandr` outputs | `Super+Shift+r` (i3 restart) re-triggers the `exec_always` polybar launcher |
