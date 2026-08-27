#!/usr/bin/env bash
#
# my_i3wm-ricing/setup.sh
#
# Complete i3wm rice installer for Debian 13 / Parrot Security (X11).
# Reproduces: i3 + gaps (Catppuccin Mocha base), picom blur, polybar,
# rofi, alacritty, dunst, flameshot screenshots, copyq clipboard,
# brightness/volume/media keys, power profiles, idle lock, pywal
# dynamic theming (wallpaper -> bar/terminal/rofi/dunst).
#
# Usage: ./setup.sh          (run as normal user; sudo prompted for apt)
#
set -euo pipefail

info() { printf '\n\033[1;34m==> %s\033[0m\n' "$1"; }
ok()   { printf '\033[1;32m ✔ %s\033[0m\n' "$1"; }
warn() { printf '\033[1;33m ! %s\033[0m\n' "$1"; }

[[ $EUID -eq 0 ]] && { echo "Run as your normal user (sudo is used internally)."; exit 1; }
command -v apt >/dev/null || { echo "This script targets Debian-based systems (apt)."; exit 1; }

BACKUP="$HOME/.config/rice-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP"
backup() { [[ -f $1 ]] && cp "$1" "$BACKUP/$(basename "$1").$(date +%s)" || true; }

info "Backing up existing configs to $BACKUP"
for f in ~/.config/i3/config ~/.config/polybar/config.ini ~/.config/rofi/config.rasi \
         ~/.config/alacritty/alacritty.toml ~/.config/picom/picom.conf ~/.config/dunst/dunstrc; do
  backup "$f"
done

info "Installing packages"
sudo apt update
sudo apt install -y \
  i3-wm i3lock picom rofi feh dunst flameshot polybar \
  alacritty lxappearance polkitd pkexec network-manager \
  network-manager-gnome brightnessctl xclip maim xdotool wmctrl \
  arandr pavucontrol playerctl thunar papirus-icon-theme \
  pamixer copyq xss-lock redshift numlockx unclutter-xfixes unzip \
  fonts-font-awesome bluez git wget tar xz-utils python3-venv \
  python3-pip imagemagick
ok "packages"

info "Installing JetBrainsMono Nerd Font"
mkdir -p ~/.local/share/fonts ~/.local/bin
cd ~/.local/share/fonts
if [[ ! -d JetBrainsMono ]]; then
  wget -q https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
  mkdir -p JetBrainsMono && tar xf JetBrainsMono.tar.xz -C JetBrainsMono
  rm -f JetBrainsMono.tar.xz
fi
fc-cache -fv >/dev/null
ok "font"

info "Installing Catppuccin Mocha GTK theme"
THEME_DIR=$(mktemp -d)
cd "$THEME_DIR"
wget -q "https://github.com/catppuccin/gtk/releases/download/v1.0.3/catppuccin-mocha-blue-standard%2Bdefault.zip"
mkdir -p ~/.themes
unzip -oq catppuccin-mocha-blue-standard+default.zip
cp -r catppuccin-mocha-blue-standard+default{,-xhdpi} ~/.themes/
rm -rf "$THEME_DIR"
ok "GTK theme (tweak icons/colors later via: lxappearance)"

info "Installing pywal (dynamic color engine)"
if [[ ! -x ~/.local/bin/wal ]]; then
  python3 -m venv ~/.local/pywal-venv
  ~/.local/pywal-venv/bin/pip install -q pywal
  ln -sf ~/.local/pywal-venv/bin/wal ~/.local/bin/wal
fi
ok "pywal"

info "Creating directories"
for d in i3 i3/scripts polybar/polybar/scripts wal/templates rofi alacritty dunst picom; do
  mkdir -p ~/.config/$d
done
mkdir -p ~/Pictures/Screenshots ~/Pictures/wallpapers

BAT=$(ls /sys/class/power_supply 2>/dev/null | grep -m1 '^BAT' || echo BAT0)
ADP=$(ls /sys/class/power_supply 2>/dev/null | grep -m1E '^(AC|ADP|ACAD)' || echo AC)
ok "battery=$BAT adapter=$ADP"

info "Writing i3 config"
cat > ~/.config/i3/config <<'EOF'
set $mod Mod4
font pango:JetBrainsMono Nerd Font 10

floating_modifier $mod

set $Term alacritty
bindsym $mod+Return exec $Term
bindsym $mod+q kill
bindsym $mod+Shift+q kill
bindsym $mod+d exec --no-startup-id sh -c 'rofi -show drun -theme-str "$(cat ~/.cache/wal/colors-rofi.rasi 2>/dev/null)"'
bindsym $mod+p exec --no-startup-id sh -c 'rofi -show run -theme-str "$(cat ~/.cache/wal/colors-rofi.rasi 2>/dev/null)"'
bindsym $mod+b exec firefox

bindsym $mod+j focus left
bindsym $mod+k focus down
bindsym $mod+l focus up
bindsym $mod+semicolon focus right
bindsym $mod+Left focus left
bindsym $mod+Down focus down
bindsym $mod+Up focus up
bindsym $mod+Right focus right

bindsym $mod+Shift+j move left
bindsym $mod+Shift+k move down
bindsym $mod+Shift+l move up
bindsym $mod+Shift+semicolon move right
bindsym $mod+Shift+Left move left
bindsym $mod+Shift+Down move down
bindsym $mod+Shift+Up move up
bindsym $mod+Shift+Right move right

bindsym $mod+h split h
bindsym $mod+v split v

bindsym $mod+f fullscreen toggle
bindsym $mod+s layout stacking
bindsym $mod+w layout tabbed
bindsym $mod+e layout toggle split
bindsym $mod+Shift+space floating toggle
bindsym $mod+space focus mode_toggle
bindsym $mod+a focus parent

set $bg    #1e1e2e
set $fg    #cdd6f4
set $acc   #89b4fa
set $red   #f38ba8
set $gray  #45475a

gaps inner 12
gaps outer 8
smart_borders on
for_window [class=".*"] border pixel 4
client.focused          $acc $bg $fg $acc $acc
client.focused_inactive $gray $bg $fg $gray $gray
client.unfocused        $bg  $bg $fg $bg  $bg

set $ws1 "1"
set $ws2 "2"
set $ws3 "3"
set $ws4 "4"
set $ws5 "5"
set $ws6 "6"
set $ws7 "7"
set $ws8 "8"
set $ws9 "9"
set $ws10 "10"

bindsym $mod+1 workspace $ws1
bindsym $mod+2 workspace $ws2
bindsym $mod+3 workspace $ws3
bindsym $mod+4 workspace $ws4
bindsym $mod+5 workspace $ws5
bindsym $mod+6 workspace $ws6
bindsym $mod+7 workspace $ws7
bindsym $mod+8 workspace $ws8
bindsym $mod+9 workspace $ws9
bindsym $mod+0 workspace $ws10

bindsym $mod+Shift+1 move container to workspace $ws1
bindsym $mod+Shift+2 move container to workspace $ws2
bindsym $mod+Shift+3 move container to workspace $ws3
bindsym $mod+Shift+4 move container to workspace $ws4
bindsym $mod+Shift+5 move container to workspace $ws5
bindsym $mod+Shift+6 move container to workspace $ws6
bindsym $mod+Shift+7 move container to workspace $ws7
bindsym $mod+Shift+8 move container to workspace $ws8
bindsym $mod+Shift+9 move container to workspace $ws9
bindsym $mod+Shift+0 move container to workspace $ws10

workspace_auto_back_and_forth yes
bindsym $mod+Tab workspace back_and_forth
bindsym $mod+Shift+minus move scratchpad
bindsym $mod+minus scratchpad show

bindsym $mod+Shift+c reload
bindsym $mod+Shift+r restart
bindsym $mod+Shift+e exec "i3-nagbar -t warning -m 'Exit i3? This ends your X session.' -B 'Yes, exit i3' 'i3-msg exit'"

bindsym $mod+r mode "resize"
mode "resize" {
        bindsym j resize shrink width 10 px or 10 ppt
        bindsym k resize grow height 10 px or 10 ppt
        bindsym l resize shrink height 10 px or 10 ppt
        bindsym semicolon resize grow width 10 px or 10 ppt
        bindsym ograve resize grow width 10 px or 10 ppt
        bindsym Left resize shrink width 10 px or 10 ppt
        bindsym Down resize grow height 10 px or 10 ppt
        bindsym Up resize shrink height 10 px or 10 ppt
        bindsym Right resize grow width 10 px or 10 ppt
        bindsym Return mode "default"
        bindsym Escape mode "default"
        bindsym $mod+r mode "default"
}

bindsym $mod+Control+l exec --no-startup-id sh -c 'img=$(find ~/Pictures/wallpapers -maxdepth 1 -type f -iname "*.png" | shuf -n1); [ -z "$img" ] && img=$(find ~/Pictures/wallpapers -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | shuf -n1) && convert "$img" /tmp/i3lock-bg.png && img=/tmp/i3lock-bg.png; i3lock -i "$img"'
bindsym $mod+Shift+x exec --no-startup-id ~/.config/i3/scripts/powermenu.sh
bindsym $mod+Ctrl+w exec --no-startup-id nm-connection-editor
bindsym $mod+Ctrl+v exec --no-startup-id copyq toggle
bindsym $mod+Ctrl+n exec --no-startup-id sh -c "pkill redshift || setsid -f redshift"
bindsym $mod+Ctrl+d exec --no-startup-id ~/.config/i3/scripts/wallpaper.sh

bindsym Print exec --no-startup-id flameshot gui
bindsym Shift+Print exec --no-startup-id sh -c "flameshot full -p \$HOME/Pictures/Screenshots -c"
bindsym Control+Print exec --no-startup-id flameshot full -c
bindsym $mod+Print exec --no-startup-id flameshot launcher

bindsym XF86MonBrightnessDown exec --no-startup-id brightnessctl set 5%-
bindsym XF86MonBrightnessUp exec --no-startup-id brightnessctl set 5%+
bindsym $mod+F5 exec --no-startup-id brightnessctl set 5%-
bindsym $mod+F6 exec --no-startup-id brightnessctl set 5%+

bindsym XF86AudioLowerVolume exec --no-startup-id pactl set-sink-volume @DEFAULT_SINK@ -5%
bindsym XF86AudioRaiseVolume exec --no-startup-id pactl set-sink-volume @DEFAULT_SINK@ +5%
bindsym XF86AudioMute exec --no-startup-id pactl set-sink-mute @DEFAULT_SINK@ toggle
bindsym XF86AudioMicMute exec --no-startup-id pactl set-source-mute @DEFAULT_SOURCE@ toggle
bindsym $mod+F11 exec --no-startup-id pactl set-sink-volume @DEFAULT_SINK@ -5%
bindsym $mod+F12 exec --no-startup-id pactl set-sink-volume @DEFAULT_SINK@ +5%
bindsym $mod+equal exec --no-startup-id pactl set-sink-volume @DEFAULT_SINK@ +5%
bindsym $mod+Shift+m exec --no-startup-id pactl set-sink-mute @DEFAULT_SINK@ toggle

bindsym XF86AudioPlay exec --no-startup-id playerctl play-pause
bindsym XF86AudioNext exec --no-startup-id playerctl next
bindsym XF86AudioPrev exec --no-startup-id playerctl previous

bindsym $mod+F1 exec --no-startup-id powerprofilesctl set performance
bindsym $mod+F2 exec --no-startup-id powerprofilesctl set balanced
bindsym $mod+F3 exec --no-startup-id powerprofilesctl set power-saver
bindsym $mod+F4 exec --no-startup-id notify-send "Power Profile" "$(powerprofilesctl get)"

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
EOF

cat > ~/.config/i3/scripts/powermenu.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
choice=$(printf 'Lock\nLogout\nSuspend\nReboot\nShutdown\n' | rofi -dmenu -i -p Power -theme-str "$(cat ~/.cache/wal/colors-rofi.rasi 2>/dev/null)")
case $choice in
  Lock) sh -c 'img=$(find ~/Pictures/wallpapers -maxdepth 1 -type f -iname "*.png" | shuf -n1); [ -z "$img" ] && img=$(find ~/Pictures/wallpapers -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | shuf -n1) && convert "$img" /tmp/i3lock-bg.png && img=/tmp/i3lock-bg.png; i3lock -i "$img"' ;;
  Logout) i3-msg exit ;;
  Suspend) systemctl suspend ;;
  Reboot) systemctl reboot ;;
  Shutdown) systemctl poweroff ;;
esac
EOF

cat > ~/.config/i3/scripts/wallpaper.sh <<'EOF'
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
EOF
chmod +x ~/.config/i3/scripts/*.sh

info "Writing polybar config"
cat > ~/.config/polybar/launch.sh <<'EOF'
#!/usr/bin/env bash
pkill -x polybar 2>/dev/null
while pgrep -x polybar >/dev/null; do sleep 0.2; done
for m in $(xrandr --query | grep ' connected' | cut -d' ' -f1); do
  MONITOR=$m polybar --reload --config="$HOME/.config/polybar/config.ini" main \
    >"$XDG_RUNTIME_DIR/polybar-$m.log" 2>&1 &
done
EOF

cat > ~/.config/polybar/scripts/volume.sh <<'EOF'
#!/bin/sh
if pamixer --get-mute | grep -q true; then
  echo ""
else
  echo " $(pamixer --get-volume)%"
fi
EOF

cat > ~/.config/polybar/scripts/bluetooth.sh <<'EOF'
#!/bin/sh
dev=$(bluetoothctl devices Connected | head -1 | cut -d' ' -f3-)
[ -n "$dev" ] && echo " $dev"
EOF

cat > ~/.config/polybar/config.ini <<EOF
include-file = ~/.cache/wal/colors-polybar

[bar/main]
monitor = \${env:MONITOR:}
width = 100%
height = 30
radius = 0
fixed-center = true
background = \${colors.bg}
foreground = \${colors.fg}
line-size = 3
module-margin = 1
padding = 0
modules-left = i3
modules-right = wlan eth volume battery cpu memory fs bluetooth date
font-0 = JetBrainsMono Nerd Font:size=11;3
tray-position = right
tray-padding = 2
wm-restack = i3
override-redirect = false
cursor-click = pointer

[module/i3]
type = internal/i3
pin-workspaces = true
strip-wsnumbers = true
enable-scroll = true
format = <label-state>
label-focused = %name%
label-focused-background = \${colors.blue}
label-focused-foreground = \${colors.base}
label-focused-padding = 2
label-unfocused = %name%
label-unfocused-foreground = \${colors.fg}
label-unfocused-padding = 2
label-visible = %name%
label-visible-foreground = \${colors.gray}
label-visible-padding = 2
label-urgent = %name%
label-urgent-background = \${colors.red}
label-urgent-foreground = \${colors.base}
label-urgent-padding = 2

[module/wlan]
type = internal/network
interface-type = wireless
interval = 3
format-connected = <label-connected>
label-connected = "%essid% %signal%%"
format-disconnected =

[module/eth]
type = internal/network
interface-type = wired
interval = 3
format-connected = <label-connected>
label-connected = " %local_ip%"
format-disconnected =

[module/volume]
type = custom/script
exec = ~/.config/polybar/scripts/volume.sh
interval = 2
format-padding = 2

[module/battery]
type = internal/battery
battery = $BAT
adapter = $ADP
poll-interval = 5
time-format = %H:%M
format-charging = <animation-charging> <label-charging>
format-discharging = <ramp-capacity> <label-discharging>
format-low = <ramp-capacity> <label-low>
format-full = <label-full>
label-charging = "CHG %percentage%%"
label-discharging = "%percentage%% (%time%)"
label-low = "%percentage%% (%time%)"
label-full = "FULL"
low-at = 20
ramp-capacity-0 =
ramp-capacity-1 =
ramp-capacity-2 =
ramp-capacity-3 =
ramp-capacity-0-foreground = \${colors.red}
ramp-capacity-1-foreground = \${colors.yellow}
animation-charging-0 =
animation-charging-1 =
animation-charging-framerate = 500

[module/cpu]
type = internal/cpu
interval = 2
format = <label>
label = " %percentage%%"

[module/memory]
type = internal/memory
interval = 2
format = <label>
label = " %percentage_used%%"

[module/fs]
type = internal/fs
interval = 30
mount-0 = /
format = <label>
label = " %percentage_free%% free"

[module/bluetooth]
type = custom/script
exec = ~/.config/polybar/scripts/bluetooth.sh
interval = 5

[module/date]
type = internal/date
interval = 30
date = "%a %d/%m"
time = "%H:%M"
label = %date%  %time%
format-padding = 4

[colors]
bg = #b81e1e2e
fg = #cdd6f4
base = #1e1e2e
blue = #89b4fa
red = #f38ba8
green = #a6e3a1
yellow = #f9e2af
gray = #45475a
EOF
chmod +x ~/.config/polybar/launch.sh ~/.config/polybar/scripts/*.sh

info "Writing app configs"
cat > ~/.config/rofi/config.rasi <<'EOF'
configuration {
    modi: "drun,run,window";
    show-icons: true;
    icon-theme: "Papirus";
    terminal: "alacritty";
    display-drun: " Apps";
    display-run: " Cmd";
    display-window: " Windows";
    drun-display-format: "{name} [<span weight='light' size='small'><i>({generic})</i></span>]";

}

* {
    background-color: transparent;
    text-color:       @text;
    font:             "JetBrainsMono Nerd Font 11";
}

window {
    transparency:     "real";
    background-color: rgba ( 30, 30, 46, 97 % );
    border:           2px 2px 2px 2px;
    border-color:     @blue;
    border-radius:    12px;
    width:            44em;
    location:         center;
}

mainbox {
    padding:         16px;
    spacing:         12px;
    children:        [ inputbar, mode-switcher, listview ];
}

inputbar {
    spacing:          10px;
    padding:          12px 16px;
    border-radius:    8px;
    background-color: @surface0;
    children:         [ prompt, entry ];
}

prompt {
    text-color: @blue;
}

entry {
    placeholder:        "Type to search…";
    placeholder-color:  @overlay;
    text-color:         @text;
    blink:              true;
    vertical-align:     0.5;
}

mode-switcher {
    spacing: 6px;
}

button {
    padding:          6px 16px;
    border-radius:    9999px;
    background-color: transparent;
    text-color:       @subtext;
}

button selected {
    background-color: @blue;
    text-color:       @base;
}

listview {
    lines:        9;
    fixed-height: true;
    spacing:      4px;
    scrollbar:    true;
}

scrollbar {
    background-color: transparent;
    handle-width:     4px;
    handle-color:     @surface1;
    border-radius:    4px;
    margin:           0 2px 0 0;
}

element {
    padding:          8px 12px;
    spacing:          12px;
    border-radius:    8px;
    background-color: transparent;
    text-color:       @text;
}

element normal.normal {
    background-color: transparent;
}

element alternate.normal {
    background-color: rgba ( 49, 50, 68, 40 % );
}

element selected.normal {
    background-color: @surface1;
    text-color:       @text;
}

element selected.active {
    background-color: @green;
    text-color:       @base;
}

element selected.urgent {
    background-color: @red;
    text-color:       @base;
}

element urgent.normal {
    text-color: @red;
}

element active.normal {
    text-color: @green;
}

element-icon {
    size: 1.5em;
}

element-text {
    text-color: @text;
    vertical-align: 0.5;
}

element-text selected.active {
    text-color: @base;
}

element-text selected.urgent {
    text-color: @base;
}
EOF

cat > ~/.config/alacritty/alacritty.toml <<'EOF'
[general]
import = ["~/.cache/wal/colors-alacritty.toml"]
[font]
size = 11
[font.normal]
family = "JetBrainsMono Nerd Font"
[window]
opacity = 0.92
padding = { x = 8, y = 8 }
EOF

cat > ~/.config/picom/picom.conf <<'EOF'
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
EOF

cat > ~/.config/dunst/dunstrc <<'EOF'
[global]
font = JetBrainsMono Nerd Font 10
background = "#1e1e2e"
foreground = "#cdd6f4"
frame_color = "#89b4fa"
corner_radius = 8
separator_color = "frame"

[urgency_low]
background = "#1e1e2e"
foreground = "#cdd6f4"
frame_color = "#45475a"
timeout = 10

[urgency_normal]
background = "#1e1e2e"
foreground = "#cdd6f4"
frame_color = "#89b4fa"
timeout = 10

[urgency_critical]
background = "#f38ba8"
foreground = "#1e1e2e"
frame_color = "#f38ba8"
timeout = 0
EOF

info "Writing pywal templates"
cat > ~/.config/wal/templates/colors-polybar <<'EOF'
[colors]
bg = {background}
fg = {foreground}
base = {background}
red = {color1}
green = {color2}
yellow = {color3}
blue = {color4}
gray = {color8}
EOF

cat > ~/.config/wal/templates/colors-alacritty.toml <<'EOF'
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
EOF

cat > ~/.config/wal/templates/colors-rofi.rasi <<'EOF'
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
EOF

cat > ~/.config/wal/templates/dunstrc <<'EOF'
[global]
font = JetBrainsMono Nerd Font 10
background = "{background}"
foreground = "{foreground}"
frame_color = "{color4}"
corner_radius = 8
separator_color = "frame"

[urgency_low]
background = "{background}"
foreground = "{foreground}"
frame_color = "{color8}"
timeout = 10

[urgency_normal]
background = "{background}"
foreground = "{foreground}"
frame_color = "{color4}"
timeout = 10

[urgency_critical]
background = "{color1}"
foreground = "{background}"
frame_color = "{color1}"
timeout = 0
EOF
ok "configs written"

info "Validating i3 config"
i3 -C -c ~/.config/i3/config && ok "i3 config valid"

WALL=$(find ~/Pictures/wallpapers -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) 2>/dev/null | head -1)
if [[ -n $WALL ]]; then
  ~/.local/bin/wal -i "$WALL" >/dev/null 2>&1 || warn "pywal preview failed (fine before first i3 login)"
  ok "palette generated"
else
  warn "add wallpapers to ~/Pictures/wallpapers for the dynamic theme"
fi

echo
ok "All done. Log out, select 'i3' at the login screen, log back in."
echo "  Super+Enter terminal    Super+d apps         Super+r resize mode"
echo "  Super+1..0 workspaces   Super+Tab last ws    Super+- scratchpad"
echo "  Print area shot         Shift+Print full     Ctrl+Print -> clipboard"
echo "  Super+F11/F12 volume    Super+Shift+m mute   Super+F5/F6 brightness"
echo "  Super+Ctrl+w wifi       Super+Ctrl+v clips   Super+Ctrl+n night light"
echo "  Super+Ctrl+d reroll wallpaper + retheme      Super+Shift+x power menu"
echo "  Super+F1..F3 power profiles                  Super+F4 show profile"
echo "  Backups: $BACKUP"
