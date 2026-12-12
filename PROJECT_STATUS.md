# CardPaper project status and roadmap

**Version** 0.1.0-rc.1

Manual QA covered one CachyOS desktop. Stable release readiness depends on interactive regression testing with matching Qt and Quickshell versions, and the compatibility checks below.

CardPaper is a keyboard- and mouse-driven wallpaper picker for Hyprland. The QML overlay handles the carousel and input. ConfigService reads Hyprland-style settings, WallpaperService scans for images, and AwwwBackend queries, previews, confirms, and restores wallpapers.

## Unreleased changes

The development checkout adds persistent collections and favorites, animated heart feedback, and per-output video restoration at login. Offscreen checks covered saving and reopening collections and favorites, keeping a removed favorite visible during its animation, and clearing it afterward. The video restore helper was checked with a simulated player. Visual verification in Hyprland and a reboot test of the saved-video workflow are still pending.

## Release candidate

- CardPaper scopes wallpaper operations to the overlay output and awww namespace. Escape takes priority over queued previews and confirmation. Failures are reported, and the overlay closes after a restoration attempt.
- The carousel keeps delegates for the visible cards and one neighbor on either side. It decodes thumbnails asynchronously, caps requested dimensions at 2048 × 2048, and blocks application of images that fail to decode.
- Source installation uses XDG directories and preserves the user's config on reinstall and uninstall. The launcher works from any working directory, detects compatible Quickshell CLI names, and prevents duplicate overlays.
- The repository includes automated checks, release documentation, and a draft Arch package recipe.

## Verification

| Scope | Result |
| --- | --- |
| Configuration and awww JSON parsing | Five Node.js tests cover bundled config, validation, parsing, and output selection. |
| Source installation | Isolated HOME and XDG directories and a temporary Unix socket cover installation, launcher errors, repeated updates and uninstall, and configuration preservation. |
| Offscreen QML | Eighteen scenarios cover configuration, scanning, rapid input, invalid images, and mocked awww operations including multi-output responses, a custom namespace, solid-color restoration, and failure paths. |
| Large collections | An offscreen 20,000-entry model and a scan of 2,048 links to a valid PNG passed. With `visible_count = 4`, the harness verified at most six card delegates. |
| Arch package | Local package metadata and payload checks were completed during initial preparation. The published archive and source checksum are pending. |

## Manual QA

The test used CachyOS, Hyprland 0.57.2, awww 0.12.1, noctalia-qs 0.0.12-2, Qt 6.12.1, and Fish with one ASUS VG24VQR at 1920×1080, 165 Hz, and scale 1.0.

- Keyboard and mouse navigation passed 8/8 each. Animation and appearance passed 9/9, preview and restoration 7/7, Hyprland keybinds 7/7, reinstall and uninstall 14/14, workspaces 7/7, and reboot and daemon autostart 7/7.
- Config passed 33/34. The unsupported `blur_fade` setting and four other inactive entries were subsequently removed from the bundled config. Existing user configs are preserved.
- Before/after awww JSON verified Escape restoration. SHA-256 checks verified that the user config and wallpapers survived reinstall or uninstall as applicable.
- Source installation and launch from another directory worked. QA also verified duplicate prevention, directory error handling, recursive scanning, process exit on close, and operation alongside Noctalia with its wallpaper feature disabled.

## Known issues and measurements

- The tested noctalia-qs package was built against Qt 6.11.2 and ran with Qt 6.12.1. Manual QA completed in that environment. Compatibility with a matching build still requires an interactive run.
- Rotated card edges showed slight stair-stepping. The offscreen probe confirmed the selected card's position at both ends with looping and animations disabled. At either end, the carousel leaves empty space where there are no more cards.
- CardPaper RSS was about 352.3 MiB idle and 346.7–357.4 MiB during navigation. The awww daemon used about 2.7–26.4 MiB RSS. Sampled lifetime-average CPU usage reached 63.6% at startup and was 7.6% on the last sample. RSS includes shared memory. The short test showed no sustained growth.
- Default thumbnails request 480×720 pixels, about 1.32 MiB nominally per 32-bit pixel buffer, or 9.23 MiB for seven buffers. The actual decoded dimensions depend on image aspect ratio. This estimate excludes temporary decoding allocations, the Qt image cache, GPU textures, and the two render layers per card for rounded masking.
- An offscreen software-rendered probe used 40 paths containing the same synthetic 1920×1080 JPEG. Snapshots at six seconds showed 66.4 MiB RSS for an empty Quickshell window, 131.4 MiB with the first card selected, 143.4 MiB with a middle card selected, and 145.4 MiB after 39 navigation steps. The probe measured aggregate process memory and did not isolate decoding, caching, or render-layer costs. It did not measure GPU memory or reproduce the Hyprland RSS readings.

## Pending compatibility coverage

- Physical multi-monitor use, mixed resolutions and refresh rates, fractional scaling, 1440p and 4K, and other Linux distributions.
- A matching Qt and Quickshell build, long-duration memory behavior, and GPU and VRAM usage.
- Interactive restoration from a solid color and with a custom awww namespace. The mocked tests cover both.
- Clean Arch or CachyOS installation and upgrades between different released versions.

The [release checklist](RELEASE_CHECKLIST.md) tracks regression and publication gates. The [README](README.md) covers installation, uninstallation, configuration, and Hyprland integration.

## Future work

- Monitor selection and handling monitor changes while the overlay is open.
- A shared backend interface and provider selection.
- Compositor-supported opacity and blur controls, including investigation of edge blur.
- Tie the navigation cooldown to animation completion.
