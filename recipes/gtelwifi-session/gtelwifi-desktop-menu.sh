#!/bin/sh
# Application and wallpaper actions for the tablet's Omarchy-like launcher.
set -eu

cache="${XDG_CACHE_HOME:-$HOME/.cache}/gtelwifi"
backgrounds="$HOME/.local/share/backgrounds"
mkdir -p "$cache"

blur_wallpaper() {
    file=$1
    [ -f "$file" ] || return 1
    tmp="$cache/lock-wallpaper.$$.jpg"
    if ffmpeg -nostdin -loglevel error -y -i "$file" -frames:v 1 \
        -vf 'scale=320:200:force_original_aspect_ratio=increase,crop=320:200,boxblur=12:2' \
        "$tmp"; then
        mv -f "$tmp" "$cache/lock-wallpaper.jpg"
    else
        rm -f "$tmp"
        return 1
    fi
}

case "${1:-}" in
    apps)
        tmp="$cache/apps.$$"
        for file in /usr/share/applications/*.desktop "$HOME"/.local/share/applications/*.desktop; do
            [ -f "$file" ] || continue
            awk -F= -v desktop="${file##*/}" '
                /^Name=/ && !name { name=substr($0,6) }
                /^NoDisplay=true$/ || /^Hidden=true$/ { hide=1 }
                /^Type=/ && $2 != "Application" { hide=1 }
                END {
                    gsub(/[\t\r\n]/," ",name)
                    if (name != "" && !hide) print name "\t" desktop
                }' "$file"
        done | sort -f -u > "$tmp"
        mv -f "$tmp" "$cache/apps"
        ;;
    wallpapers)
        tmp="$cache/wallpapers.$$"
        for file in "$backgrounds"/*.jpg "$backgrounds"/*.jpeg "$backgrounds"/*.png "$backgrounds"/*.webp; do
            [ -f "$file" ] || continue
            name=${file##*/}
            printf '%s\t%s\n' "$name" "$file"
        done | sort -f > "$tmp"
        mv -f "$tmp" "$cache/wallpapers"
        ;;
    favorite-toggle)
        desktop=${2:?desktop ID required}
        case "$desktop" in *[!A-Za-z0-9._-]*|.*|*..*) exit 2 ;; esac
        case "$desktop" in *.desktop) ;; *) exit 2 ;; esac
        [ -f "$HOME/.local/share/applications/$desktop" ] || [ -f "/usr/share/applications/$desktop" ] || exit 1
        favorites_dir="$HOME/.config/gtelwifi"
        mkdir -p "$favorites_dir"
        exec flock -o -x "$favorites_dir/.favorites.lock" "$0" favorite-toggle-worker "$desktop"
        ;;
    favorite-toggle-worker)
        desktop=${2:?desktop ID required}
        case "$desktop" in *[!A-Za-z0-9._-]*|.*|*..*) exit 2 ;; esac
        case "$desktop" in *.desktop) ;; *) exit 2 ;; esac
        [ -f "$HOME/.local/share/applications/$desktop" ] || [ -f "/usr/share/applications/$desktop" ] || exit 1
        favorites_dir="$HOME/.config/gtelwifi"
        favorites="$favorites_dir/favorites"
        mkdir -p "$favorites_dir"
        tmp="$favorites_dir/.favorites.$$"
        if [ -f "$favorites" ] && grep -Fxq -- "$desktop" "$favorites"; then
            awk -v id="$desktop" '$0 != id' "$favorites" > "$tmp"
        else
            if [ -f "$favorites" ]; then cat "$favorites" > "$tmp"; else : > "$tmp"; fi
            printf '%s\n' "$desktop" >> "$tmp"
        fi
        mv -f "$tmp" "$favorites"
        ;;
    launch)
        desktop=${2:?desktop ID required}
        case "$desktop" in *[!A-Za-z0-9._-]*|.*|*..*) exit 2 ;; esac
        export MOZ_USE_XINPUT2=1
        exec gtk-launch "$desktop"
        ;;
    wallpaper)
        file=${2:?image path required}
        case "$file" in
            "$backgrounds"/*.jpg|"$backgrounds"/*.jpeg|"$backgrounds"/*.png|"$backgrounds"/*.webp) ;;
            *) exit 2 ;;
        esac
        [ -f "$file" ] || exit 1
        blur_wallpaper "$file" || true
        printf '%s\n' "$file" > "$cache/wallpaper.new"
        mv -f "$cache/wallpaper.new" "$cache/wallpaper"
        exec feh --bg-fill "$file"
        ;;
    blur-current)
        file=$(cat "$cache/wallpaper" 2>/dev/null || true)
        [ -n "$file" ] || file="$backgrounds/abstract-spectrum.jpg"
        blur_wallpaper "$file"
        ;;
    suspend) exec "$HOME/.local/bin/gtelwifi-suspend" --suspend ;;
    reboot) exec sudo -n reboot ;;
    poweroff) exec sudo -n poweroff ;;
    *) echo 'usage: gtelwifi-desktop-menu.sh apps|wallpapers|favorite-toggle|launch|wallpaper|blur-current|suspend|reboot|poweroff [target]' >&2; exit 2 ;;
esac
