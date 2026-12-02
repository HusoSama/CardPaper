import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: backend

    property bool closeAfterUpdate: false
    property string originalWallpaper: ""
    property string pendingWallpaper: ""
    property real transitionDuration: 0.35
    property string transitionType: "fade"

    signal failed(string message)
    signal finished
    signal originalWallpaperLoaded(string path)

    function confirmWallpaper(path) {
        if (!path)
            return;

        closeAfterUpdate = true;
        setWallpaper(path);
    }
    function getCurrentWallpaper() {
        if (queryProcess.running)
            return;

        queryProcess.running = true;
    }
    function restoreWallpaper() {
        if (!originalWallpaper)
            return;

        closeAfterUpdate = true;
        setWallpaper(originalWallpaper);
    }
    function setWallpaper(path) {
        if (!path)
            return;

        if (setter.running) {
            pendingWallpaper = path;
            return;
        }

        setter.command = ["awww", "img", path, "--transition-type", backend.transitionType, "--transition-duration", String(backend.transitionDuration)];

        setter.running = true;
    }

    Process {
        id: setter

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    console.error("[AwwwBackend]", text);
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                console.log("[AwwwBackend] Wallpaper updated");
            } else {
                console.error("[AwwwBackend] Exit code:", exitCode);
            }

            if (backend.pendingWallpaper) {
                const path = backend.pendingWallpaper;
                backend.pendingWallpaper = "";
                backend.setWallpaper(path);
                return;
            }

            if (backend.closeAfterUpdate) {
                backend.closeAfterUpdate = false;

                if (exitCode === 0) {
                    backend.finished();
                } else {
                    backend.failed("Wallpaper update failed");
                }
            }
        }
    }
    Process {
        id: queryProcess

        command: ["awww", "query"]

        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/currently displaying: image: (.+)/);

                if (!match) {
                    console.error("[AwwwBackend] Wallpaper not found");
                    return;
                }

                backend.originalWallpaper = match[1].trim();

                console.log("[AwwwBackend] Original wallpaper:", backend.originalWallpaper);

                backend.originalWallpaperLoaded(backend.originalWallpaper);
            }
        }
    }
}
