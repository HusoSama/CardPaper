# CardPaper v0.1.0-rc.1

This release candidate provides an animated Hyprland wallpaper carousel. Browse with the arrow keys, mouse wheel, or clicks. Press Enter to keep a wallpaper or Escape to restore the starting state.

## Installation and uninstallation

Extract the source archive and run these commands from the extracted directory as your regular user. Install compatible Quickshell and Qt builds and awww 0.12.1 or newer first. See the [README](https://github.com/HusoSama/CardPaper/blob/v0.1.0-rc.1/README.md) for the full dependency list and Hyprland integration.

```sh
./scripts/install.sh
"$HOME/.local/bin/cardpaper" --version
```

Start `awww-daemon` in your Hyprland session if it is not running. Set `general.wallpaper_path` in `${XDG_CONFIG_HOME:-$HOME/.config}/cardpaper/cardpaper.conf`, then run `cardpaper` or invoke `"$HOME/.local/bin/cardpaper"`.

To uninstall, run `./scripts/uninstall.sh` from the extracted source directory using the same XDG environment as installation. User configuration and wallpaper files are preserved.

## Tested environment

Manual QA covered CachyOS, Hyprland 0.57.2, awww 0.12.1, noctalia-qs 0.0.12-2, Qt 6.12.1, and Fish on a single 1920×1080 monitor at 165 Hz and scale 1.0. It verified installation, keyboard and mouse input, animation, wallpaper restoration, config and wallpaper preservation, the Lua keybind, and daemon autostart after reboot.

## Known issues

- The tested noctalia-qs build used Qt 6.11.2 at build time and Qt 6.12.1 at runtime. Interactive regression testing with matching versions is pending.
- Rotated card edges can show slight stair-stepping. Short manual samples measured about 352 MiB idle RSS and a peak of about 357 MiB. RSS includes shared memory.
- Legacy opacity, blur, and backend provider keys in older configs are ignored. Configure compositor blur through Hyprland.

## Unverified compatibility

Physical multi-monitor setups, mixed resolutions and refresh rates, fractional scaling, 1440p and 4K, other distributions, matching Qt and Quickshell builds, long-duration memory behavior, GPU and VRAM usage, upgrades between released versions, and interactive restoration from a solid color or with a custom awww namespace remain unverified. Solid-color and namespace handling have automated mock coverage.
