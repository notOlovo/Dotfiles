#!/usr/bin/env bash
# Data for the wallpaper menu (Quickshell).
#   wallpaper.sh list        — lines "current(0|1)<TAB>image<TAB>thumbnail"
#   wallpaper.sh set IMAGE   — change the wallpaper

dotfiles=$(readlink -f "$(dirname "$(readlink -f "$0")")/../../../../..")
thumbs="${XDG_CACHE_HOME:-$HOME/.cache}/theme/thumbs"

case $1 in
    list)
        mkdir -p "$thumbs"
        cur=$(awk -F' = ' '/^wallpaper/ {print $2}' "${XDG_CONFIG_HOME:-$HOME/.config}/waypaper/config.ini")
        cur=$(readlink -f "${cur/#\~/$HOME}")

        # 16:10 thumbnails — once per file, large PNGs are slow to load
        for f in "$dotfiles"/wallpaper/*.{jpg,jpeg,png,webp}; do
            [[ -f $f ]] || continue
            base=${f##*/}
            thumb="$thumbs/${base%.*}.jpg"
            [[ -f $thumb && $thumb -nt $f ]] ||
                magick "$f[0]" -thumbnail 320x200^ -gravity center -extent 320x200 -quality 85 "$thumb"
            [[ $(readlink -f "$f") == "$cur" ]] && is=1 || is=0
            printf '%s\t%s\t%s\n' "$is" "$f" "$thumb"
        done
        ;;
    set)
        # The waypaper hook (on-wallpaper.sh) updates the "From wallpaper" palette and the login screen
        exec waypaper --wallpaper "$2" >/dev/null 2>&1
        ;;
esac
