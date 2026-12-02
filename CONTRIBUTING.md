# Contributing to CardPaper

Use a topic branch and keep each change focused. Preserve the existing carousel interaction, Hyprland-style config and backend separation. Discuss substantial architecture or compatibility changes in an issue before implementation.

Run these checks from the project root.

```sh
node tests/unit.test.cjs
tests/install.sh
tests/runtime.sh
(cd packaging && makepkg --printsrcinfo)
git diff --check
```

The runtime tests use an offscreen Quickshell instance, temporary directories and a mock awww CLI. Select a different local executable with `CARDPAPER_QS=/path/to/qs`. Node.js is a development dependency. The installation tests use an isolated home directory and leave the current desktop settings alone.

For compositor, input and wallpaper changes, follow the manual checks in [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md). Include the distribution, Hyprland, Quickshell, Qt and awww versions, test results and any scenario you could not reproduce. Remove private paths and other personal data from logs before posting. Update [PROJECT_STATUS.md](PROJECT_STATUS.md) when a milestone changes and [CHANGELOG.md](CHANGELOG.md) for user-facing changes.
