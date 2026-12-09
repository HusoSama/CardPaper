# CardPaper

CardPaper is a keyboard-friendly wallpaper picker for Hyprland. Browse photos and videos in an animated carousel, preview them on your desktop, and press Enter to keep one or Escape to restore the wallpaper you started with.

[Install](#installation) · [Controls](#usage) · [Configuration](#configuration) · [Changelog](CHANGELOG.md)

## v0.1.5 demo

https://github.com/user-attachments/assets/8b250e0a-1a3d-4fd9-8fd0-bd0280dc7ba9

## Features

- JPG, JPEG, PNG and WebP wallpapers through awww.
- MP4, WebM, MKV and MOV wallpapers through optional mpvpaper support. Videos loop without audio and use a decoded frame for the card thumbnail.
- Keyboard, mouse wheel, touchpad and click navigation. Cards and spacing scale to fit the configured visible count.
- A translucent backdrop that transitions to the selected wallpaper's dominant color, with an optional outline.
- Recursive scanning, live configuration reload, and per-user installation.

## Installation

CardPaper targets Hyprland on Arch Linux and CachyOS.

- **Image wallpapers:** awww 0.12.1+, Quickshell with Wayland layer-shell support, Qt image plugins (`qt6-imageformats` on Arch), GNU findutils, and GNU coreutils.
- **Video wallpapers (optional):** FFmpeg, [mpvpaper](https://github.com/GhostNaN/mpvpaper) 1.9+, and a running systemd user manager.

Install the current development checkout (`main`) as your regular user:

```sh
git clone https://github.com/HusoSama/CardPaper.git
cd CardPaper
./scripts/install.sh
```

Rerun `./scripts/install.sh` after updating the checkout. Installation preserves your existing config and installs the launcher at `~/.local/bin/cardpaper`. To try it without installing, run `qs --no-duplicate --path "$PWD/shell.qml"` from the checkout. The launcher accepts `qs`, `quickshell`, or `noctalia-qs`; use `CARDPAPER_QS` to select a specific executable.

## Usage

Start `awww-daemon` in your Hyprland session if it is not already running. Set `general.wallpaper_path` to your collection in `${XDG_CONFIG_HOME:-$HOME/.config}/cardpaper/cardpaper.conf`, then launch `cardpaper` or `~/.local/bin/cardpaper`.

| Input | Action |
| --- | --- |
| Left or Right, mouse wheel, touchpad scroll | Browse cards |
| Click a card | Select it and preview it on the desktop when live preview is enabled |
| Enter | Apply the selected wallpaper and close |
| Escape | Restore the starting wallpaper if it changed and close |

The picker opens on the current wallpaper if it finds it in the collection. Otherwise, it selects the first item. Videos remain active after confirmation for the current Wayland session. Escape can restore still wallpapers, solid colors reported by awww, and videos started by CardPaper.

## Configuration

The [bundled configuration](config/cardpaper.conf) provides these values for fresh installations. Settings in an existing user config take precedence. Add one setting per line inside its section and use `#` for comments.

| Section | Setting | Bundled value and behavior |
| --- | --- | --- |
| `general` | `wallpaper_path` | `~/Pictures/Wallpaper`. Relative paths resolve from the home directory. |
| `general` | `recursive_scan`, `live_preview`, `loop` | All `true`. Include subdirectories, preview selections on the desktop, and wrap at the ends. |
| `appearance` | `overlay_height` | `60` percent of screen height. |
| `appearance` | `background_visible` | `true`. Set to `false` to hide the colored backdrop and its outline while keeping the cards visible. |
| `appearance` | `container_left_margin`, `container_right_margin` | `0`, `0` logical pixels. Insets the backdrop, cards, and footer. Large margins shrink proportionally to leave room for the cards. |
| `appearance` | `background_border` | `true`. Set to `false` to fade the backdrop at the top and bottom edges. Earlier configs can still use `blur_border`. |
| `cards` | `width`, `height`, `spacing`, `border_radius` | `240`, `360`, `60`, `16` logical pixels before fitting. |
| `cards` | `rotation`, `selected_scale` | `8` degrees and `1.2×`. |
| `cards` | `visible_count` | `7`. Accepts 1 to 31. An even count fits one extra card on the right. |
| `animations` | `enabled`, `duration` | `true`, `350` ms. |
| `controls` | `scroll_delay` | `350` ms between wheel actions. |
| `backend` | `namespace` | Empty for the default awww daemon. Match any custom namespace used by awww-daemon. |
| `backend` | `transition_type`, `transition_duration` | `fade`, `350` ms for awww. |

To hide the backdrop and leave 64 logical pixels of space on each side, add these settings to the existing `appearance` block in your user config:

```ini
background_visible = false
container_left_margin = 64
container_right_margin = 64
```

## Hyprland keybinding

For `hyprland.conf`:

```ini
exec-once = awww-daemon
bind = SUPER, W, exec, ~/.local/bin/cardpaper
```

For `hyprland.lua`:

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("awww-daemon")
end)
hl.bind("SUPER + W", hl.dsp.exec_cmd("~/.local/bin/cardpaper"))
```

Use one daemon startup entry. The picker uses the layer namespace `cardpaper-tint`.

## Troubleshooting

- **No video cards** Check `ffmpeg -version` and `mpvpaper --help`. CardPaper scans for videos when FFmpeg and a version of mpvpaper with layer selection are available. Check `systemctl --user status` if a card appears but playback fails.
- **Desktop preview unavailable** Run `awww query --json` inside the Hyprland session and check that it reports the target output. For a custom awww socket, add `--namespace NAME`.
- **Empty carousel** Check the wallpaper path, file permissions and supported formats. A file whose thumbnail cannot be decoded cannot be applied.
- **Launcher errors** Run `~/.local/bin/cardpaper --check-dependencies` to verify the base tools. For a Qt build mismatch, set `CARDPAPER_QS` to a compatible Quickshell executable.

CardPaper targets the first output reported by Quickshell. It manages playback for that output and recognizes videos launched by CardPaper. Restoration can fail if the compositor or wallpaper process stops. See [PROJECT_STATUS.md](PROJECT_STATUS.md) for the prerelease verification history.

## Uninstallation

Run `./scripts/uninstall.sh` from the checkout with the same XDG environment used for installation. The installer and uninstaller preserve user settings.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for the test commands. CardPaper uses the [MIT License](LICENSE).
