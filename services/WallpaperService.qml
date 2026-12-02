import QtQuick
import Quickshell
import Quickshell.Io
import "../backends"

Item {
    id: root

    property var config: ({})
    readonly property string originalWallpaper: backend.originalWallpaper
    property bool recursiveScan: config.general?.recursive_scan ?? true
    property string wallpaperPath: config.general?.wallpaper_path ?? "~/Pictures/Wallpaper"
    property var wallpapers: []

    signal failed(string message)
    signal finished

    function confirmWallpaper(path) {
        backend.confirmWallpaper(path);
    }
    function restoreWallpaper() {
        backend.restoreWallpaper();
    }
    function scan() {
        if (scanner.running)
            return;

        const path = wallpaperPath.replace(/^~(?=\/|$)/, Quickshell.env("HOME"));

        const args = ["find", path];

        if (!recursiveScan) {
            args.push("-maxdepth", "1");
        }

        args.push("-type", "f", "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")");

        scanner.command = args;
        scanner.running = true;
    }
    function setWallpaper(path) {
        backend.setWallpaper(path);
    }

    Component.onCompleted: scan()
    onRecursiveScanChanged: scan()
    onWallpaperPathChanged: scan()

    AwwwBackend {
        id: backend

        transitionDuration: (root.config.backend?.transition_duration ?? 350) / 1000
        transitionType: root.config.backend?.transition_type ?? "fade"

        Component.onCompleted: backend.getCurrentWallpaper()
        onFailed: message => root.failed(message)
        onFinished: root.finished()
    }
    Process {
        id: scanner

        stdout: StdioCollector {
            onStreamFinished: {
                root.wallpapers = text.split("\n").filter(path => path.length > 0).sort();

                console.log("Wallpapers found:", root.wallpapers.length);
            }
        }
    }
}
