#!/usr/bin/env bash
# Color theme and font for the desktop, terminal and terminal apps.
#   theme.sh pick     choose a theme in fuzzel
#   theme.sh toggle   dark/light
#   theme.sh font     choose a font in fuzzel
#   theme.sh style    choose a wallpaper style in fuzzel, kept when the theme changes
#   theme.sh opacity  transparent/opaque, remembered for dark and light separately
#   theme.sh apply    write everything again, after editing a palette, template, the border or gaps
#
# A theme is ~/.config/hypr/theme/palettes/<name>/{dark,light}: key=value colors, nvim (a
# colorscheme from a plugin in Neovim's init.lua) and optionally wallpaper (a file in
# ~/Pictures/wallpapers), for when the style has none.
# The wallpaper for a style is the first image in ~/Pictures/wallpapers/<theme>/<style>.
# Each app has a template using those keys as {{key}}. Both modes are rendered to
# ~/.local/state/theme/{dark,light}, and "current" there links to the one in use.
set -euo pipefail

src="$HOME/.config/hypr/theme"
conf="${XDG_CONFIG_HOME:-$HOME/.config}"
out="$HOME/.local/state/theme"
wallpapers="$HOME/Pictures/wallpapers"
default_wallpaper=overpass-sunset.jpg
styles=(floral anime landscape minimal videogame color)
declare -A opacity_on=([dark]=90 [light]=95)   # percent, when transparent
border=2   # px, for windows, dunst, fuzzel, the lock screen and slurp
gaps_in=4    # px on each side of a window, so twice this between two; notifications too
gaps_out=8   # px to the screen edge; notifications sit one full gap inside the window border
# Sizes that hosts/<hostname>.sh may override, for a smaller or scaled screen
notify_width=410 notify_font=12                  # px, pt
launcher_width=45 launcher_font=13 launcher_line=28   # characters, pt, px
lock_scale=100   # percent; hyprlock ignores the monitor's scale
host_sizes="$conf/hypr/hosts/$(</proc/sys/kernel/hostname).sh"
[[ ! -f $host_sizes ]] || . "$host_sizes"
fonts=("FiraCode Nerd Font" "CaskaydiaCove Nerd Font" "JetBrainsMono Nerd Font")

name=$(cat "$out/name" 2>/dev/null || echo catppuccin)
mode=$(cat "$out/mode" 2>/dev/null || echo dark)
font=$(cat "$out/font" 2>/dev/null || echo "${fonts[0]}")
style=$(cat "$out/style" 2>/dev/null || echo "${styles[0]}")
declare -A transparent=(
  [dark]=$(cat "$out/transparent-dark" 2>/dev/null || echo on)
  [light]=$(cat "$out/transparent-light" 2>/dev/null || echo off)
)

say() { "$conf/hypr/scripts/notify.sh" "$@" || true; }
die() { echo "theme.sh: $*" >&2; exit 1; }
list() { (cd "$src/palettes" && printf '%s\n' *); }
list_fonts() { local f; for f in "${fonts[@]}"; do if fc-list -q "$f"; then echo "$f"; fi; done; }

# render <mode>: fill in every template with that mode's palette
render() {
  local palette="$src/palettes/$name/$1" script key value wallpaper=$default_wallpaper styled opacity=100 alpha
  [[ ${transparent[$1]} = on ]] && opacity=${opacity_on[$1]}
  printf -v alpha %02x $(( (opacity * 255 + 50) / 100 ))
  printf -v opacity %d.%02d $((opacity / 100)) $((opacity % 100))
  [[ -f $palette ]] || die "$name has no $1 palette"
  script="s/{{name}}/$name/g;s/{{mode}}/$1/g;s/{{font}}/$font/g;s/{{opacity}}/$opacity/g;s/{{alpha}}/$alpha/g;s/{{border}}/$border/g;s/{{gaps_in}}/$gaps_in/g;s/{{gaps_out}}/$gaps_out/g;s/{{notify_margin}}/$((gaps_out + border + 2 * gaps_in))/g;s/{{gap_between}}/$((2 * gaps_in))/g;"
  for key in notify_width notify_font launcher_width launcher_font launcher_line; do
    script+="s/{{$key}}/${!key}/g;"
  done
  # The lock screen's sizes at 100%; the clock is in 1/1024 pt
  for key in lock_box_w=380 lock_box_h=66 lock_wide_w=640 lock_clock_h=140 lock_fail_h=64 lock_fail_y=75 lock_clock_font=73728; do
    script+="s/{{${key%=*}}}/$(( ${key#*=} * lock_scale / 100 ))/g;"
  done
  while IFS='=' read -r key value; do
    case $key in
      ''|'#'*) ;;
      wallpaper) wallpaper=$value ;;
      *) script+="s/{{$key}}/$value/g;" ;;
    esac
  done < "$palette"
  # Wallpapers aren't in the repo, so this machine may not have it
  [[ -f $wallpapers/$wallpaper ]] || wallpaper=$default_wallpaper
  wallpaper="$wallpapers/$wallpaper"
  styled=$(find -L "$wallpapers/$name/$style" -maxdepth 1 -type f ! -name '.*' 2>/dev/null | sort | sed -n 1p || true)
  [[ -z $styled ]] || wallpaper=$styled
  script+="s|{{wallpaper}}|$(sed 's/[&|\\]/\\&/g' <<< "$wallpaper")|g"
  mkdir -p "$out/$1"
  for template in "$src"/templates/*; do
    sed "$script" "$template" > "$out/$1/${template##*/}"
  done
  echo "$wallpaper" > "$out/$1/wallpaper"
  if grep -nE '\{\{[a-z]' "$out/$1"/* >&2; then die "$palette is missing the keys above"; fi
}

# Ask a running app to reload, but only if it handles the signal (else it would die)
reload() {
  local pid mask
  [[ -d /proc/self ]] || return 0
  for pid in $(pgrep -u "$UID" -x "$1"); do
    mask=$(awk '/^SigCgt/ { print $2 }' "/proc/$pid/status" 2>/dev/null) || continue
    (( 0x${mask:-0} & 0x800 )) && kill -USR2 "$pid"
  done
  return 0
}

apply() {
  local m
  render dark
  render light
  ln -sfn "$mode" "$out/current"
  echo "$font" > "$out/font"
  echo "$name" > "$out/name"
  echo "$style" > "$out/style"
  for m in dark light; do echo "${transparent[$m]}" > "$out/transparent-$m"; done
  echo "$mode" > "$out/mode"   # last: Neovim watches this folder

  # Apps that only look in their own config folder
  if [[ -d $conf/ghostty ]]; then
    mkdir -p "$conf/ghostty/themes"
    for m in dark light; do cp "$out/$m/ghostty" "$conf/ghostty/themes/theme-$m"; done
    # The empty line drops the config's own font, which is only the fallback
    printf 'font-family = ""\nfont-family = %s\n' "$font" > "$conf/ghostty/font"
  fi
  if [[ -d $conf/yazi ]]; then
    for m in dark light; do
      mkdir -p "$conf/yazi/flavors/theme-$m.yazi"
      cp "$out/$m/yazi.toml" "$conf/yazi/flavors/theme-$m.yazi/flavor.toml"
      cp "$out/$m/yazi.tmtheme.xml" "$conf/yazi/flavors/theme-$m.yazi/tmtheme.xml"
    done
  fi
  if [[ -d $conf/btop ]]; then
    mkdir -p "$conf/btop/themes"
    cp "$out/current/btop.theme" "$conf/btop/themes/current.theme"
  fi

  if command -v gsettings >/dev/null; then   # Ghostty, GTK portal, libadwaita
    [[ $mode = light ]] && m=Adwaita || m=Adwaita-dark
    gsettings set org.gnome.desktop.interface gtk-theme "$m" || true
    gsettings set org.gnome.desktop.interface color-scheme "prefer-$mode" || true
    gsettings set org.gnome.desktop.interface monospace-font-name "$font 11" || true
  fi
  reload ghostty
  reload btop

  if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    awww img --transition-type wipe --transition-duration 1 --transition-fps 120 "$(cat "$out/current/wallpaper")" || true
    hyprctl reload >/dev/null || true
    "$conf/hypr/scripts/notifications.sh" reload >/dev/null || true
  fi
}

case ${1:-} in
  pick)
    pkill -x fuzzel && exit
    name=$(list | fuzzel --config="$out/current/fuzzel.ini" --dmenu --only-match --placeholder="Theme (now $name)") || exit 0
    apply ;;
  toggle)
    [[ $mode = dark ]] && mode=light || mode=dark
    apply
    say theme Appearance "${mode^}" ;;
  font)
    pkill -x fuzzel && exit
    font=$(list_fonts | fuzzel --config="$out/current/fuzzel.ini" --dmenu --only-match --placeholder="Font (now ${font% Nerd Font})") || exit 0
    apply ;;
  style)
    pkill -x fuzzel && exit
    style=$(printf '%s\n' "${styles[@]}" | fuzzel --config="$out/current/fuzzel.ini" --dmenu --only-match --placeholder="Wallpaper style (now $style)") || exit 0
    apply ;;
  opacity)
    [[ ${transparent[$mode]} = on ]] && transparent[$mode]=off || transparent[$mode]=on
    apply
    [[ ${transparent[$mode]} = on ]] && text="On · ${opacity_on[$mode]}%" || text=Off
    say opacity Transparency "$text" ;;
  apply) apply ;;
  *) die "use pick, toggle, font, style, opacity or apply" ;;
esac
