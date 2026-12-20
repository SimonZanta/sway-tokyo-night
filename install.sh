#!/bin/sh
set -e
cd "$(dirname "$0")"

sudo apt install -y sway swaybg waybar mako-notifier fuzzel foot gtklock swaylock \
    blueman network-manager-gnome pulseaudio-utils playerctl brightnessctl grim jq fonts-ubuntu

mkdir -p ~/.config ~/.local/share/fonts/NerdFontsSymbols
cp -r config/. ~/.config/
sed -i "s|__HOME__|$HOME|" ~/.config/gtklock/config.ini
cp fonts/*.ttf ~/.local/share/fonts/NerdFontsSymbols/
fc-cache -f
gsettings set org.blueman.general plugin-list "['!StatusNotifierItem']"

if [ -n "$SWAYSOCK" ]; then
    swaymsg reload
    [ -x ~/.config/sway/apply-popup-scale.sh ] && ~/.config/sway/apply-popup-scale.sh || true
    makoctl reload 2>/dev/null || true
fi
