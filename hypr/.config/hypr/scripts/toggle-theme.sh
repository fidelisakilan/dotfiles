#!/usr/bin/env bash
# Toggle dark (Catppuccin Mocha) / light (Catppuccin Latte) across Hyprland, the shell,
# Ghostty, Neovim, yazi and btop.
dir="$HOME/.config/hypr"
state="$dir/.theme"
current=$(cat "$state" 2>/dev/null || echo dark)
[ "${1:-}" ] && new="$1" || { [ "$current" = dark ] && new=light || new=dark; }

# Wallpaper per mode. awww swaps it without a gap (hyprpaper briefly showed
# Hyprland's default wallpaper); the lock screen reads wallpaper.conf.
[ "$new" = light ] && wall=tropic_island_day.jpg || wall=tropic_island_night.jpg
echo "path = ~/Pictures/wallpapers/$wall" > "$dir/wallpaper.conf"
awww img --transition-type none "$HOME/Pictures/wallpapers/$wall"

[ "$new" = light ] && gtk=Adwaita || gtk=Adwaita-dark
gsettings set org.gnome.desktop.interface gtk-theme "$gtk"
gsettings set org.gnome.desktop.interface color-scheme "prefer-$new"   # Ghostty, GTK portal, libadwaita

# btop reads this on its next start
sed -i "s/^color_theme = .*/color_theme = \"shell-$new\"/" "$HOME/.config/btop/btop.conf"

# satty loads theme.css (imported by overrides.css) on its next start
cp "$HOME/.config/satty/themes/$new.css" "$HOME/.config/satty/theme.css"

# hyprland.lua, the shell and Neovim all follow this file; the shell reads its
# colors from ~/.config/quickshell/themes/<mode>.
echo "$new" > "$state"
hyprctl reload
