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
    property bool sawSlide: false
    readonly property bool videoTest: mode.startsWith("video-")
    readonly property string videoPath: directory + "/video/clip with spaces.MP4"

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
            test.videoTest ? "/video" :
            test.mode === "missing-dir" ? "/missing" : "/initial") } })
    }

    Window {
        width: 128
        height: 128
        visible: test.mode === "backdrop" || test.mode === "video-commit"

        WallpaperBackdrop {
            id: tint

            anchors.fill: parent
            imagePath: test.mode === "backdrop" || test.mode === "video-commit" ? carousel.selectedPath : ""
            videoPoster: test.mode === "video-commit" ? (carousel.selectedCard?.posterSource ?? "") : ""
        }
    }

    Carousel {
        id: carousel

        width: test.mode === "fit" ? 720 : 1920
        height: test.mode === "fit" ? 340 : 650

        config: ({ general: { loop: true }, cards: { visible_count: 4 }, animations: { enabled: test.mode === "rapid" || test.mode === "jump", duration: 350 } })
        queryComplete: true
        originalWallpaper: test.directory + (test.mode === "backdrop" ? "/red.png" : "/initial/good.png")
        wallpapers: test.videoTest ? scanner.wallpapers : test.mode === "backdrop" ? [test.directory + "/green.png", originalWallpaper]
            : test.mode === "large-scan" ? scanner.wallpapers : ["jump", "fit"].includes(test.mode) ? Array.from({ length: 11 }, (_, index) => test.directory + "/initial/" + index + ".png")
            : test.mode === "large"
            ? Array.from({ length: 20000 }, (_, index) => test.directory + "/initial/" + index + ".png")
            : [test.directory + "/initial/bad.png", originalWallpaper]

        onConfirmed: test.confirmations++
        onWallpaperSelected: test.previews++
        onCancelled: test.cancellations++
    }

    Component.onCompleted: {
        if (videoTest || ["cancel", "commit", "restore-fails", "color", "wrong-output", "daemon-down", "slow-query", "same-image", "failed-confirm"].includes(mode))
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
            if (test.videoTest) {
                if (test.phase || !backend.queryComplete)
                    return;
                if (test.mode === "video-commit" && (!carousel.selectionReady || tint.dominantColor.r < 0.8))
                    return;
                test.phase++;
                if (test.mode === "video-commit") {
                    test.check(carousel.selectedPath === test.videoPath, "scan and decode a video poster");
                    backend.requestWallpaper(test.videoPath, true);
                } else if (test.mode === "video-cancel") {
                    test.check(backend.originalWallpaper === "/original.png", "start with a still wallpaper");
                    backend.requestWallpaper(test.videoPath, false);
                    backend.restoreWallpaper();
                } else {
                    test.check(backend.originalWallpaper === test.videoPath, "recognize the managed desktop video");
                    if (test.mode === "video-to-image") {
                        backend.requestWallpaper("/original.png", true);
                    } else {
                        backend.requestWallpaper("/preview.png", false);
                        backend.restoreWallpaper();
                    }
                }
                return;
            }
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
                test.check(configService.config.cards.visible_count === (test.mode === "config" ? 3 : 8), "XDG config or bundled fallback");
            } else if (test.mode === "backdrop") {
                if (test.phase === 0) {
                    test.check(carousel.selectedIndex === 1 && carousel.selectedPath === carousel.originalWallpaper,
                               "desktop wallpaper supplies the initial selection and backdrop");
                    if (tint.dominantColor.r < 0.75 || tint.dominantColor.g > 0.2)
                        return;
                    const panelColor = tint.gradient.stops[1].color;
                    test.check(panelColor.r === tint.dominantColor.r && Math.abs(panelColor.a - 0.90) < 0.01,
                               "panel uses the sampled color at 90 percent opacity");
                    carousel.previous();
                    test.phase++;
                    return;
                }
                if (test.phase === 1) {
                    test.check(carousel.selectedIndex === 0 && tint.imagePath === test.directory + "/green.png",
                               "browsing changes the backdrop source");
                    if (tint.dominantColor.g < 0.7 || tint.dominantColor.r > 0.2)
                        return;
                    carousel.next();
                    test.phase++;
                    return;
                }
                if (test.phase === 2) {
                    if (tint.dominantColor.r < 0.75 || tint.dominantColor.g > 0.2)
                        return;
                    carousel.wallpapers = [test.directory + "/green.png"];
                    test.phase++;
                    return;
                }
                test.check(carousel.selectedIndex === 0 && tint.imagePath === test.directory + "/green.png",
                           "first wallpaper supplies the selection and backdrop when desktop wallpaper is absent");
                if (tint.dominantColor.g < 0.7 || tint.dominantColor.r > 0.2)
                    return;
            } else if (test.mode === "fit") {
                if (test.phase === 0) {
                    carousel.config = ({ cards: { visible_count: 10 }, animations: { enabled: false } });
                    test.phase++;
                    return;
                }
                const visibleCards = carousel.children.filter(child => child.wallpaperIndex !== undefined && child.visible);
                test.check(visibleCards.length === 10 && carousel.cardFit < 1, "requested cards fit in a narrow overlay");
                for (const card of visibleCards) {
                    for (const x of [0, card.width]) {
                        for (const y of [0, card.height]) {
                            const corner = card.mapToItem(carousel, x, y);
                            test.check(corner.x >= 0 && corner.x <= carousel.width &&
                                       corner.y >= 0 && corner.y <= carousel.height, "transformed card fits inside overlay");
                        }
                    }
                }
            } else if (test.mode === "jump") {
                if (test.phase === 0) {
                    carousel.selectCard(2, 2);
                    test.check(carousel.visualCenter === 0, "two-card jump starts at the old center");
                    test.phase++;
                    return;
                }
                const delegates = carousel.children.filter(child => child.wallpaperIndex !== undefined);
                if (carousel.visualCenter < 2) {
                    const outgoing = delegates.find(card => card.position === 0);
                    const target = delegates.find(card => card.position === 2);
                    test.check(outgoing && target && Math.abs(target.x - outgoing.x - 2 * (carousel.cardWidth + carousel.cardSpacing) * carousel.cardFit) < 0.01,
                               "both cards move together during the jump");
                    test.sawSlide = true;
                    return;
                }
                test.check(test.sawSlide && carousel.selectedIndex === 2 && carousel.selectedCard.selectedAmount === 1,
                           "two-card jump settles on the target");
                test.check(delegates.length === 6, "temporary cards are pruned after the jump");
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
