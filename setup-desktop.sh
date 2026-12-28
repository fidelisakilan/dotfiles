#!/usr/bin/env bash
# Install and link the Hyprland desktop. Safe to run again.
#   ./setup-desktop.sh         packages, then links
#   ./setup-desktop.sh link    links only
# Per-machine settings: hypr/.config/hypr/hosts/<hostname>.lua
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

install_fedora() {
  sudo dnf copr enable lionheartp/Hyprland
  # Only satty comes from this one; its Hyprland packages would clash.
  sudo dnf copr enable sdegler/hyprland
  sudo dnf config-manager setopt "copr:copr.fedorainfracloud.org:sdegler:hyprland.includepkgs=satty"
  sudo dnf install --setopt=install_weak_deps=False \
    hyprland hyprlock hypridle fuzzel dunst awww uwsm xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
    xdg-terminal-exec grim slurp satty wl-clipboard hyprsunset brightnessctl playerctl \
    btop nnn jq stow xrdb ddcutil libnotify gtk3 pulseaudio-utils python3-gobject python3-cairo gtk4-layer-shell uv ly
  uv tool install terminaltexteffects  # tte, for the screensaver
}

install_arch() {
  sudo pacman -S --needed hyprland hyprlock hypridle fuzzel dunst awww uwsm xdg-desktop-portal-hyprland \
    xdg-desktop-portal-gtk xdg-terminal-exec grim slurp satty wl-clipboard hyprsunset \
    brightnessctl playerctl btop nnn jq stow xorg-xrdb ddcutil libnotify gtk3 \
    libpulse python-terminaltexteffects python-gobject python-cairo gtk4-layer-shell ttf-firacode-nerd ttf-cascadia-code-nerd ttf-jetbrains-mono-nerd ly
}

if [[ ${1:-} != link ]]; then
  if command -v dnf >/dev/null; then install_fedora
  elif command -v pacman >/dev/null; then install_arch
  else echo "unsupported distro: install the packages by hand, then run: $0 link" >&2; exit 1
  fi
  # The power key suspends instead of powering off.
  sudo install -d /etc/systemd/logind.conf.d
  printf '[Login]\nHandlePowerKey=suspend\n' | sudo tee /etc/systemd/logind.conf.d/10-power-key.conf >/dev/null
fi

# Real directories, so files these apps write stay out of the repo.
mkdir -p ~/.config/{btop,nnn} ~/.local/bin ~/.local/share/dbus-1/services ~/Pictures/wallpapers
stow -t ~ hypr shell-apps
# Links to theme files that are no longer in the repo
find ~/.config/btop -xtype l -delete

# Colors for every app; keeps the current theme if there is one.
~/.config/hypr/scripts/theme.sh apply
[[ -e ~/.config/btop/btop.conf ]] || touch ~/.config/btop/btop.conf
if grep -q '^color_theme' ~/.config/btop/btop.conf; then
  sed -i 's/^color_theme = .*/color_theme = "current"/' ~/.config/btop/btop.conf
else
  echo 'color_theme = "current"' >> ~/.config/btop/btop.conf
fi
echo "Linked. Log out and pick the Hyprland session."
