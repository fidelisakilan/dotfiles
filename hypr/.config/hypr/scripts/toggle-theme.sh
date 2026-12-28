#!/usr/bin/env bash
# Toggle dark (Catppuccin Mocha) / light (Catppuccin Latte) across Hyprland, dunst, fuzzel,
# Ghostty, Neovim, yazi and btop.
dir="$HOME/.config/hypr"
state="$dir/.theme"
current=$(cat "$state" 2>/dev/null || echo dark)
[ "${1:-}" ] && new="$1" || { [ "$current" = dark ] && new=light || new=dark; }

# Same wallpaper in both modes. awww swaps it without a gap (hyprpaper briefly showed
# Hyprland's default wallpaper). The lock screen's is set in hyprlock.conf.
wall=overpass-sunset.jpg
awww img --transition-type none "$HOME/Pictures/wallpapers/$wall"

[ "$new" = light ] && gtk=Adwaita || gtk=Adwaita-dark
gsettings set org.gnome.desktop.interface gtk-theme "$gtk"
gsettings set org.gnome.desktop.interface color-scheme "prefer-$new"   # Ghostty, GTK portal, libadwaita

# btop reads this on its next start
sed -i "s/^color_theme = .*/color_theme = \"shell-$new\"/" "$HOME/.config/btop/btop.conf"

# satty loads theme.css (imported by overrides.css) on its next start
cp "$HOME/.config/satty/themes/$new.css" "$HOME/.config/satty/theme.css"

# hyprland.lua, the launcher and Neovim all follow this file
echo "$new" > "$state"
hyprctl reload
"$dir/scripts/notifications.sh" reload
