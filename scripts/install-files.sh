#!/bin/sh
# Shared payload layout for source installs and makepkg.
set -eu

source_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
destination=${1:?missing application directory}

# Keep the payload explicit so a local scratch file never becomes installed data.
copy_file() {
    if [ -L "$destination/$1" ]; then
        printf 'CardPaper: refusing symlink %s\n' "$destination/$1" >&2
        exit 1
    fi
    install -m "$2" -T -- "$source_dir/$3" "$destination/$1"
}

install -d -- "$destination"
for directory in backends components config services; do
    if [ -L "$destination/$directory" ]; then
        printf 'CardPaper: refusing symlink directory %s\n' "$destination/$directory" >&2
        exit 1
    fi
    install -d -- "$destination/$directory"
done

for file in shell.qml VERSION backends/AwwwBackend.qml backends/AwwwQuery.js \
    components/Carousel.qml components/CollectionEditor.qml components/Spinner.qml components/WallpaperBackdrop.qml components/WallpaperCard.qml config/cardpaper.conf \
    services/Media.js services/ConfigParser.js services/ConfigService.qml services/WallpaperService.qml; do
    copy_file "$file" 644 "$file"
done
copy_file backends/video-wallpaper 755 backends/video-wallpaper
copy_file cardpaper 755 scripts/cardpaper
