# CardPaper

CardPaper is a keyboard-focused wallpaper selector for Hyprland. It displays images as horizontal cards and previews them with `awww`.

## Dependencies

- A Hyprland session
- Quickshell (`qs`) and a Qt 6 installation compatible with it. `noctalia-qs` is used in development.
- `awww` and a running `awww-daemon`
- `find`, `timeout`, and `/bin/sh`

## Running

Verify that you can access the daemon using the `awww query` command. If the daemon is not running, start `awww-daemon` in a separate terminal. Launch CardPaper from the project root directory with the following command.

```sh
qs -p .
```

| Input | Action |
| --- | --- |
| Left and right arrow keys, mouse wheel, or click on a card | Select wallpaper |
| Enter | Apply selection and exit |
| Escape | Restore default image and exit |

If the startup image cannot be found, CardPaper will disable the live preview. Pressing Enter attempts to apply the selection; pressing Escape exits immediately. A failed application or restore command will display an error in the terminal and reopen the controls.

## Configuration

Specify your image folder for `general.wallpaper_path` in the [`config/cardpaper.conf`](config/cardpaper.conf) file.

