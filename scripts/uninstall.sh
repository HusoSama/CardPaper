#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$script_dir/paths.sh"
[ "$#" -eq 0 ] || fail "Usage: scripts/uninstall.sh"

if [ -e "$app_dir" ] || [ -L "$app_dir" ]; then
    managed_install || fail "Cannot identify a CardPaper user installation at $app_dir"
    for directory in backends components config services; do
        [ ! -L "$app_dir/$directory" ] || fail "Unexpected symlink: $app_dir/$directory"
    done
    rm -f -- "$app_dir/shell.qml" "$app_dir/VERSION" "$app_dir/cardpaper" \
        "$app_dir/backends/AwwwBackend.qml" "$app_dir/backends/AwwwQuery.js" "$app_dir/backends/video-wallpaper" \
        "$app_dir/components/Carousel.qml" "$app_dir/components/CollectionEditor.qml" "$app_dir/components/Spinner.qml" "$app_dir/components/WallpaperBackdrop.qml" "$app_dir/components/WallpaperCard.qml" \
        "$app_dir/config/cardpaper.conf" "$app_dir/services/Media.js" "$app_dir/services/ConfigParser.js" \
        "$app_dir/services/ConfigService.qml" "$app_dir/services/WallpaperService.qml"
    for directory in backends components config services; do
        rmdir -- "$app_dir/$directory" 2>/dev/null || :
    done
    # Keep ownership information when there are additional files.
    remaining=$(find "$app_dir" -mindepth 1 -maxdepth 1 ! -name '.cardpaper-user-install' -print -quit)
    if [ -z "$remaining" ]; then
        rm -f -- "$marker"
        rmdir -- "$app_dir"
    else
        printf 'CardPaper: kept additional files in %s\n' "$app_dir"
    fi
fi
if managed_launcher; then
    rm -f -- "$launcher"
fi
printf 'CardPaper user files removed. Settings kept at %s\n' "$config_dir"
