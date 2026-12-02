import QtQuick
import Quickshell.Io

Item {
    id: backend

    property bool closeAfterUpdate: false
    readonly property bool canPreview: queryComplete && originalWallpaper !== ""
    property bool queryComplete: false
    property string originalWallpaper: ""
    property string pendingWallpaper: ""
    property real transitionDuration: 0.35
    property string transitionType: "fade"

    signal failed(string message)
    signal finished

    function confirmWallpaper(path) {
        if (!path)
            return;

        closeAfterUpdate = true;
        setWallpaper(path);
    }
    function restoreWallpaper() {
        if (!canPreview) {
            finished();
            return;
        }

        confirmWallpaper(originalWallpaper);
    }
    function setWallpaper(path) {
        if (setter.running) {
            pendingWallpaper = path;
            return;
        }

        // Report an unavailable awww executable through the normal exit handler.
        setter.command = ["/bin/sh", "-c", "exec timeout -k 1s 10s awww \"$@\"", "awww", "img", path, "--transition-type", transitionType, "--transition-duration", String(transitionDuration)];
        setter.running = true;
    }
    function finishUpdate(exitCode, exitStatus) {
        if (pendingWallpaper) {
            const path = pendingWallpaper;
            pendingWallpaper = "";
            setWallpaper(path);
            return;
        }

        const shouldClose = closeAfterUpdate;
        closeAfterUpdate = false;
        if (exitCode !== 0 || exitStatus !== 0) {
            failed(setterError.text.trim() || (exitCode === 124 ? "Wallpaper update timed out" : "Wallpaper update failed"));
        } else if (shouldClose) {
            finished();
        }
    }

    Process {
        id: setter

        stderr: StdioCollector {
            id: setterError
        }

        onExited: (exitCode, exitStatus) => backend.finishUpdate(exitCode, exitStatus)
    }
    Process {
        command: ["/bin/sh", "-c", "exec timeout -k 1s 3s awww query"]
        running: true

        stdout: StdioCollector {
            id: queryOutput
        }
        stderr: StdioCollector {
            id: queryError
        }

        onExited: (exitCode, exitStatus) => {
            const match = queryOutput.text.match(/currently displaying: image: (.+)/);
            if (exitCode === 0 && exitStatus === 0 && match) {
                backend.originalWallpaper = match[1];
            } else {
                backend.failed(queryError.text.trim() || (exitCode === 124 ? "Wallpaper query timed out" : "Could not determine the current wallpaper"));
            }
            backend.queryComplete = true;
        }
    }
}
