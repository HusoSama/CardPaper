#!/bin/sh
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
qs_bin=${CARDPAPER_QS:-qs}
command -v "$qs_bin" >/dev/null 2>&1
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/app" "$work/bin" "$work/initial" "$work/collection" "$work/empty" "$work/final" "$work/xdg/cardpaper" "$work/runtime"
chmod 700 "$work/runtime"
"$repo/scripts/install-files.sh" "$work/app"
mkdir "$work/app/tests"
cp "$repo/tests/Runtime.qml" "$work/app/tests/"
printf 'import "tests"\nRuntime {}\n' > "$work/app/shell.qml"
printf 'cards {\nvisible_count = 3\n}\n' > "$work/xdg/cardpaper/cardpaper.conf"
# Tiny PNG for decoding tests. Corrupt files retain a supported extension.
printf '%s' 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNwKJgAAAI0AUEWm4oIAAAAAElFTkSuQmCC' | base64 -d > "$work/initial/good.png"
printf 'invalid PNG\n' > "$work/initial/bad.png"
cp "$work/initial/good.png" "$work/final/special #%.png"
for index in $(seq 1 2048); do
    ln "$work/initial/good.png" "$work/collection/$index.png"
done

cat > "$work/bin/awww" <<'MOCK'
#!/bin/sh
set -eu
if [ "$1" = query ]; then
    [ "$2" = --json ] && [ "$3" = --namespace ] && [ "$4" = test ] || exit 90
    case "$CARDPAPER_TEST_MODE" in
        daemon-down) echo 'no daemon socket for this namespace' >&2; exit 1 ;;
        slow-query) sleep 8 ;;
    esac
    case "$CARDPAPER_TEST_MODE" in
        color) displaying='"color":"123abc"' ;;
        *) displaying='"image":"/original.png"' ;;
    esac
    mode_output=DP-1
    [ "$CARDPAPER_TEST_MODE" != wrong-output ] || mode_output=DP-8
    printf '{"test":[{"name":"DP-2","displaying":{"image":"/leave-alone.png"}},{"name":"%s","displaying":{%s}}]}\n' "$mode_output" "$displaying"
    exit 0
fi

[ "$2" = --namespace ] && [ "$3" = test ] && [ "$4" = --outputs ] && [ "$5" = DP-1 ] || exit 91
for last do :; done
printf '%s %s\n' "$1" "$last" >> "$CARDPAPER_TEST_DIR/calls"
if [ "$CARDPAPER_TEST_MODE" = restore-fails ] && [ "$last" = /original.png ]; then
    echo "daemon unavailable during restore" >&2
    exit 1
fi
if [ "$CARDPAPER_TEST_MODE" = failed-confirm ] && [ "$last" = /confirm.png ]; then
    echo "daemon rejected the update" >&2
    exit 1
fi
sleep 0.1
MOCK
real_find=$(command -v find)
cat > "$work/bin/find" <<MOCK
#!/bin/sh
sleep 0.1
exec "$real_find" "\$@"
MOCK
chmod +x "$work/bin/"*

for mode in config default-config scan empty-dir missing-dir large large-scan images rapid cancel color commit same-image restore-fails wrong-output daemon-down slow-query failed-confirm; do
    : > "$work/calls"
    config_home=$work/xdg
    [ "$mode" != default-config ] || config_home=$work/nonexistent
    env -u WAYLAND_DISPLAY -u DISPLAY QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME= \
        XDG_RUNTIME_DIR="$work/runtime" XDG_CONFIG_HOME="$config_home" CARDPAPER_TEST_DIR="$work" \
        CARDPAPER_TEST_MODE="$mode" PATH="$work/bin:$PATH" timeout 12s "$qs_bin" --path "$work/app" --no-color > "$work/log" 2>&1 || {
        cat "$work/log"
        exit 1
    }
    if ! grep -F "PASS $mode" "$work/log"; then
        cat "$work/log"
        exit 1
    fi
    case "$mode" in
        cancel|restore-fails) printf 'img /preview.png\nimg /original.png\n' | diff - "$work/calls" ;;
        color) printf 'img /preview.png\nclear 123abc\n' | diff - "$work/calls" ;;
        commit) printf 'img /preview.png\nimg /confirm.png\n' | diff - "$work/calls" ;;
        failed-confirm) printf 'img /preview.png\nimg /confirm.png\nimg /original.png\n' | diff - "$work/calls" ;;
        *) [ ! -s "$work/calls" ] ;;
    esac
done
