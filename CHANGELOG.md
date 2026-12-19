# Changelog

## Unreleased

## [0.2.0] - 2026-12-20

- Play looping video wallpapers with mpvpaper and generate thumbnails with FFmpeg.
- Configure the backdrop and margins, match the backdrop to the selected wallpaper, and show a spinner while applying changes.
- Create and edit named wallpaper collections, browse them vertically, and toggle favorites on the focused card with F.
- Show the active collection above the carousel and the focused card’s favorite action in the footer. Video cards use a play icon.
- Animate favorite changes with a pink heart and three expanding rings. Removing a favorite splits the heart before the card leaves the favorites view.
- Smooth horizontal card movement and add a directional transition between collections.
- Remember confirmed videos per output and restore them at login with the optional Hyprland startup entry.

## [0.1.0-rc.1]

- First public release candidate with a keyboard- and mouse-driven animated carousel.
- Add XDG configuration, per-user install and uninstall scripts, a launcher and a draft Arch package recipe.
- Scope wallpaper operations to the overlay output and restore the initial image or RGB color on Escape.
- Prioritize cancellation over pending preview or confirmation requests, report daemon errors and bound external command runtimes.
- Limit delegates and thumbnail size, reject undecodable selections and preserve selection across rescans when possible.
- Add automated configuration, installation and offscreen runtime checks.
- Remove unsupported opacity, blur, and backend provider entries from the bundled config. The installer preserves existing user configs.
- Record single-monitor CachyOS manual QA results and pending compatibility checks.
