#!/bin/sh
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export HOME="$work/home" XDG_DATA_HOME="$work/data dir" XDG_CONFIG_HOME="$work/config dir"
export PATH="$work/bin:$HOME/.local/bin:$PATH" CARDPAPER_QS="$work/bin/noctalia-qs"
mkdir -p "$work/bin" "$HOME/.local/bin"

cat > "$work/bin/noctalia-qs" <<'MOCK'
#!/bin/sh
case "$1" in
    --version) echo 'noctalia-qs 0.0.12' ;;
    --help) echo '--no-duplicate --path' ;;
    *) [ "$1" = --no-duplicate ] && [ "$2" = --path ] && [ -f "$3" ] ;;
esac
MOCK
printf '#!/bin/sh\nprintf "%%s\\n" "--json --namespace"\n' > "$work/bin/awww"
cp "$work/bin/awww" "$work/bin/awww-daemon"
chmod +x "$work/bin/"*

mkdir -p "$XDG_CONFIG_HOME/cardpaper"
printf 'user settings\n' > "$XDG_CONFIG_HOME/cardpaper/cardpaper.conf"
printf 'foreign binary\n' > "$HOME/.local/bin/cardpaper"
if "$repo/scripts/install.sh" > "$work/error" 2>&1; then
    echo "unexpected overwrite of the launcher" >&2
    exit 1
fi
grep -q 'already in use' "$work/error"
grep -qx 'foreign binary' "$HOME/.local/bin/cardpaper"
rm "$HOME/.local/bin/cardpaper"

"$repo/scripts/install.sh"
"$repo/scripts/install.sh"
[ "$(cd / && cardpaper --version)" = "CardPaper $(cat "$repo/VERSION")" ]
[ -f "$XDG_DATA_HOME/cardpaper/backends/AwwwQuery.js" ]
for file in "$repo"/components/*.qml; do
    [ -f "$XDG_DATA_HOME/cardpaper/components/$(basename "$file")" ]
done
grep -qx 'user settings' "$XDG_CONFIG_HOME/cardpaper/cardpaper.conf"

if WAYLAND_DISPLAY= cardpaper > "$work/error" 2>&1; then
    echo "unexpected launch without Wayland" >&2
    exit 1
fi
grep -q 'WAYLAND_DISPLAY is unset' "$work/error"
if WAYLAND_DISPLAY="$work/nonexistent" cardpaper > "$work/error" 2>&1; then
    echo "unexpected launch without a socket" >&2
    exit 1
fi
grep -q 'Wayland socket unavailable' "$work/error"
node - "$work/socket" <<'NODE'
const { spawnSync } = require("node:child_process");
const net = require("node:net");
const socket = process.argv[2];
const server = net.createServer().listen(socket, () => {
    const result = spawnSync("cardpaper", {
        cwd: "/",
        env: { ...process.env, WAYLAND_DISPLAY: socket },
        stdio: "inherit",
    });
    if (result.status !== 0)
        process.exitCode = 1;
    server.close();
});
NODE
if CARDPAPER_QS="$work/nonexistent" cardpaper --check-dependencies > "$work/error" 2>&1; then
    echo "unexpected detection of a missing Quickshell" >&2
    exit 1
fi
grep -q 'No compatible Quickshell' "$work/error"

"$repo/scripts/uninstall.sh"
"$repo/scripts/uninstall.sh"
[ ! -e "$XDG_DATA_HOME/cardpaper" ]
[ ! -L "$HOME/.local/bin/cardpaper" ]
grep -qx 'user settings' "$XDG_CONFIG_HOME/cardpaper/cardpaper.conf"

rm "$XDG_CONFIG_HOME/cardpaper/cardpaper.conf"
"$repo/scripts/install.sh"
cmp "$repo/config/cardpaper.conf" "$XDG_CONFIG_HOME/cardpaper/cardpaper.conf"
touch "$XDG_DATA_HOME/cardpaper/unmanaged"
"$repo/scripts/uninstall.sh"
[ -f "$XDG_DATA_HOME/cardpaper/unmanaged" ]
echo "PASS install, repeated update, launcher errors and uninstall"
