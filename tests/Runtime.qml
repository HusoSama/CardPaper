import QtQuick
import Quickshell
import "../backends"
import "../components"
import "../services"

ShellRoot {
    id: test

    property string mode: Quickshell.env("CARDPAPER_TEST_MODE")
    property string directory: Quickshell.env("CARDPAPER_TEST_DIR")
    property int failures: 0
    property int phase: 0
    property int confirmations: 0
    property int previews: 0
    property int cancellations: 0

    function check(condition, message) {
        if (!condition) {
            console.error("FAIL " + mode + ": " + message);
            Qt.exit(1);
            throw new Error(message);
        }
    }

    ConfigService { id: configService }

    AwwwBackend {
        id: backend
        output: "DP-1"
        socketNamespace: "test"
        onFailed: message => {
            console.log("EXPECTED ERROR:", message);
            test.failures++;
        }
        onFinished: {
            if (["restore-fails", "wrong-output", "daemon-down", "slow-query"].includes(test.mode))
                test.check(test.failures === 1, "failure was reported");
            console.log("PASS " + test.mode);
            Qt.quit();
        }
    }

    WallpaperService {
        id: scanner
        config: ({ general: { wallpaper_path: test.directory + (
            test.mode === "large-scan" ? "/collection" :
            test.mode === "empty-dir" ? "/empty" :
            test.mode === "missing-dir" ? "/missing" : "/initial") } })
    }

    Carousel {
        id: carousel

        config: ({ general: { loop: true }, cards: { visible_count: 4 }, animations: { enabled: test.mode === "rapid", duration: 350 } })
        queryComplete: true
        originalWallpaper: test.directory + "/initial/good.png"
        wallpapers: test.mode === "large-scan" ? scanner.wallpapers : test.mode === "large"
            ? Array.from({ length: 20000 }, (_, index) => test.directory + "/initial/" + index + ".png")
            : [test.directory + "/initial/bad.png", originalWallpaper]

        onConfirmed: test.confirmations++
        onWallpaperSelected: test.previews++
        onCancelled: test.cancellations++
    }

    Component.onCompleted: {
        if (["cancel", "commit", "restore-fails", "color", "wrong-output", "daemon-down", "slow-query", "same-image", "failed-confirm"].includes(mode))
            backend.startSession();
    }

    Timer {
        interval: 25
        running: test.mode === "scan"
        onTriggered: scanner.config = ({ general: { wallpaper_path: test.directory + "/final" } })
    }

    Timer {
        interval: 50
        repeat: true
        running: true

        onTriggered: {
            if (test.mode === "scan") {
                if (scanner.scanMessage === "Scanning wallpapers…")
                    return;
                test.check(scanner.wallpapers.length === 1 && scanner.wallpapers[0].endsWith("/final/special #%.png"), "latest scan");
            } else if (test.mode === "empty-dir" || test.mode === "missing-dir") {
                if (scanner.scanMessage === "Scanning wallpapers…")
                    return;
                test.check(scanner.wallpapers.length === 0, "scanner returns an empty list");
                test.check(scanner.scanMessage === (test.mode === "empty-dir" ? "No supported wallpaper files" : "Cannot scan wallpaper directory"), "scan diagnostic");
            } else if (test.mode === "large-scan") {
                if (!carousel.selectionReady)
                    return;
                test.check(scanner.wallpapers.length === 2048, "scan large collection");
                test.check(carousel.children.filter(child => child.wallpaperIndex !== undefined).length === 6, "load only nearby thumbnails");
            } else if (test.mode === "large") {
                const delegates = carousel.children.filter(child => child.wallpaperIndex !== undefined);
                test.check(delegates.length === 6 && delegates.filter(card => card.visible).length === 4, "bounded card window");
                carousel.previous();
                test.check(carousel.selectedIndex === 19999, "loop navigation");
                const afterWrap = carousel.children.filter(child => child.wallpaperIndex !== undefined);
                test.check(afterWrap.length === 6 && afterWrap.filter(card => card.visible).length === 4, "bounded after wrapping");
            } else if (test.mode === "config" || test.mode === "default-config") {
                if (!configService.ready)
                    return;
                test.check(configService.config.cards.visible_count === (test.mode === "config" ? 3 : 5), "XDG config or bundled fallback");
            } else if (test.mode === "rapid") {
                carousel.previous();
                for (let index = 0; index < 25; index++)
                    carousel.next();
                test.check(carousel.selectedIndex === 0, "animation cooldown blocks rapid navigation");
                carousel.closing = true;
                carousel.cancelSelection();
                carousel.cancelSelection();
                test.check(test.cancellations === 1, "Escape interrupts confirmation once");
            } else if (test.mode === "images") {
                if (test.phase === 0) {
                    if (!carousel.selectionReady)
                        return;
                    carousel.previous();
                    test.phase++;
                    return;
                }
                if (!carousel.selectionMessage)
                    return;
                carousel.confirmSelection();
                test.check(!carousel.selectionReady && !test.confirmations && !test.previews, "corrupted image must stay ineligible for awww");
            } else {
                if (!backend.queryComplete)
                    return;
                if (["wrong-output", "daemon-down", "slow-query"].includes(test.mode)) {
                    test.check(!backend.original, "no snapshot for a different monitor");
                    backend.restoreWallpaper();
                    return;
                }
                if (test.phase++ > 0) {
                    if (test.mode === "failed-confirm" && test.failures)
                        backend.restoreWallpaper();
                    return;
                }
                test.check(backend.sessionOutput === "DP-1" && backend.original !== null, "snapshot on overlay output");
                if (test.mode === "same-image") {
                    backend.requestWallpaper(backend.originalWallpaper, true);
                    return;
                }
                backend.requestWallpaper("/preview.png", false);
                backend.requestWallpaper("/superseded.png", false);
                backend.requestWallpaper("/confirm.png", true);
                if (test.mode !== "commit" && test.mode !== "failed-confirm")
                    backend.restoreWallpaper();
                return;
            }
            console.log("PASS " + test.mode);
            Qt.quit();
        }
    }
}
