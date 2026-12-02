# CardPaper v0.1.0-rc.1 checklist

## Repository and checks

- [x] Set `VERSION` to `0.1.0-rc.1` and the draft PKGBUILD to `0.1.0_rc.1`.
- [x] Prepare changelog, release notes, install and uninstall instructions, and GitHub templates.
- [x] Validate package metadata and payload locally.
- [x] Obtain approval to publish the MIT-licensed prerelease.
- [ ] Review the final diff and confirm the Actions checks pass on GitHub.
- [ ] Check that the exact revision has no personal paths, credentials or test artifacts.
- [x] Obtain authorization to commit, push, and publish the GitHub prerelease.

## Manual QA and remaining verification

- [x] Complete single-monitor CachyOS QA for source install, arbitrary-directory launch, keyboard and mouse navigation, animation, live preview and image restoration, Lua keybind, workstation restart, daemon autostart, and settings and wallpaper preservation.
- [x] Remove the unsupported bundled config entries identified in QA.
- [ ] Re-run interactive regression checks on the final candidate with matching Qt and Quickshell versions. The original session used noctalia-qs built for Qt 6.11.2 with Qt 6.12.1 at runtime.
- [ ] Test physical multi-monitor setups, mixed resolutions and refresh rates, fractional scaling, 1440p and 4K displays, and other Linux distributions.
- [ ] Test interactive solid-color restoration and a custom awww namespace. The mocked runtime suite covers both.
- [ ] Measure long-duration memory behavior and GPU/VRAM usage. Evaluate rotated card edges while measuring rendering cost.
- [ ] Test real upgrades between released versions once an earlier release exists.

## Manual regression procedure

1. Record the distro, `hyprctl version`, `qs --version`, Qt and `awww --version`. Install into a fresh regular-user account on an Arch or CachyOS test system. Verify the launcher from another directory and the keybind with the session PATH.
2. Record `awww query --json` first. Use real JPG, PNG and WebP fixtures. Check key, scroll, click, selection animation, wrapping and the disabled-live-preview setting. Confirm and verify the final wallpaper through awww.
3. Rapidly change selection and press Escape during a preview and during confirmation. Compare the after-state with the initial query. Repeat with a custom namespace, two different output wallpapers, and a solid color on the target. Verify the other monitor stays unchanged.
4. Test a nonexistent directory, an empty directory, a corrupt image, a wrong daemon namespace and a stopped daemon in the test session. Confirm error feedback and Escape closure.
5. Use a large real collection and watch startup, scrolling and wrap behavior. Check key repeat and wheel events. Verify single-instance behavior and that any configured compositor blur still applies.
6. Reinstall over an edited config and uninstall twice. Verify the config contents are preserved. Run a local package installation and removal in the test system when the release archive is available.

## Publish the prerelease

Push the reviewed commit and wait for the GitHub Actions `Checks` workflow to succeed on that exact commit. Create and push the annotated `v0.1.0-rc.1` tag for the verified commit, then publish with `gh release create v0.1.0-rc.1 --verify-tag --prerelease --title "CardPaper v0.1.0-rc.1" --notes-file RELEASE_NOTES.md`. Verify that GitHub marks the result as a prerelease.

Stable publication and AUR submission require separate approval. Before an AUR submission, verify the source archive and checksum, generate `.SRCINFO`, and run `makepkg --verifysource` and a clean build.
