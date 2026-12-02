#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$script_dir/paths.sh"
[ "$#" -eq 0 ] || fail "Usage: scripts/install.sh"
"$script_dir/cardpaper" --check-dependencies

if [ -e "$app_dir" ] || [ -L "$app_dir" ]; then
    managed_install || fail "Installation directory is already in use: $app_dir"
fi
if [ -e "$launcher" ] || [ -L "$launcher" ]; then
    managed_launcher || fail "Command path is already in use: $launcher"
fi

mkdir -p -- "$app_dir" "$bin_dir" "$config_dir"
if [ ! -f "$marker" ]; then
    (set -C; printf '%s\n' 'CardPaper user installation' > "$marker")
fi
"$script_dir/install-files.sh" "$app_dir"

config=$config_dir/cardpaper.conf
if [ ! -e "$config" ] && [ ! -L "$config" ]; then
    (set -C; umask 077; cat -- "$app_dir/config/cardpaper.conf" > "$config")
else
    printf 'CardPaper: preserving %s\n' "$config"
fi
if ! managed_launcher; then
    ln -s -- "$app_dir/cardpaper" "$launcher"
fi

printf 'CardPaper installed at %s\n' "$launcher"
case ":${PATH:-}:" in
    *":$bin_dir:"*) ;;
    *) printf 'Add %s to your session PATH or use the absolute command above.\n' "$bin_dir" ;;
esac
