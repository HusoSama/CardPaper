# Sourced by install.sh and uninstall.sh.
fail() {
    printf 'CardPaper: %s\n' "$*" >&2
    exit 1
}

[ -n "${HOME:-}" ] || fail "HOME is unset"
case "${XDG_DATA_HOME:-}" in /*) data_home=$XDG_DATA_HOME ;; *) data_home=$HOME/.local/share ;; esac
case "${XDG_CONFIG_HOME:-}" in /*) config_home=$XDG_CONFIG_HOME ;; *) config_home=$HOME/.config ;; esac
app_dir=$data_home/cardpaper
config_dir=$config_home/cardpaper
bin_dir=$HOME/.local/bin
launcher=$bin_dir/cardpaper
marker=$app_dir/.cardpaper-user-install

managed_install() {
    [ ! -L "$app_dir" ] && [ ! -L "$marker" ] && [ -f "$marker" ] &&
        [ "$(cat -- "$marker")" = "CardPaper user installation" ]
}

managed_launcher() {
    [ -L "$launcher" ] && [ "$(readlink -- "$launcher")" = "$app_dir/cardpaper" ]
}
