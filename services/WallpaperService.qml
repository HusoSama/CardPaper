import QtQuick
import Quickshell
import Quickshell.Io
import "../backends"
import "ConfigParser.js" as Settings
import "Media.js" as Media

Item {
    id: root

    readonly property bool queryComplete: backend.queryComplete
    readonly property bool applying: backend.busy
    property int scanRevision: 0
    property bool videoAvailable: false
    property bool videoToolsChecked: false
    property string output: ""
    property string scanMessage: "Scanning wallpapers…"
    property var config: ({})
    readonly property string originalWallpaper: backend.originalWallpaper
    property bool recursiveScan: config.general?.recursive_scan ?? Settings.defaults.general.recursive_scan
    property string wallpaperPath: config.general?.wallpaper_path ?? Settings.defaults.general.wallpaper_path
    property var wallpapers: []

    signal failed(string message)
    signal finished

    function confirmWallpaper(path) {
        backend.requestWallpaper(path, true);
    }
    function restoreWallpaper() {
        backend.restoreWallpaper();
    }
    function requestScan() {
        scanRevision++;
        scanMessage = "Scanning wallpapers…";
        Qt.callLater(scan);
    }
    function scan() {
        if (scanner.running || !videoToolsChecked)
            return;

        if (!wallpaperPath.trim()) {
            wallpapers = [];
            scanMessage = "No wallpaper directory configured";
            return;
        }

        const path = wallpaperPath.replace(/^~(?=\/|$)/, Quickshell.env("HOME"));

        const directory = path.startsWith("/") ? path : Quickshell.env("HOME") + "/" + path;
        const args = ["/bin/sh", "-c", 'if [ ! -d "$1" ]; then printf "Not a wallpaper directory: %s\\n" "$1" >&2; exit 1; fi; exec find -H "$@"', "find", directory];

        if (!recursiveScan) {
            args.push("-maxdepth", "1");
        }

        args.push("-type", "f", "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp");
        if (videoAvailable) {
            for (const extension of Media.videoExtensions)
                args.push("-o", "-iname", "*." + extension);
        }
        args.push(")", "-print0");

        scanner.revision = scanRevision;
        scanner.command = args;
        scanner.running = true;
    }
    function setWallpaper(path) {
        backend.requestWallpaper(path, false);
    }

    function startSession() {
        backend.startSession();
    }

    Component.onCompleted: requestScan()
    onRecursiveScanChanged: requestScan()
    onWallpaperPathChanged: requestScan()

    AwwwBackend {
        id: backend

        output: root.output
        socketNamespace: root.config.backend?.namespace ?? ""
        transitionDuration: (root.config.backend?.transition_duration ?? Settings.defaults.backend.transition_duration) / 1000
        transitionType: root.config.backend?.transition_type ?? Settings.defaults.backend.transition_type

        onFailed: message => root.failed(message)
        onFinished: root.finished()
    }
    Process {
        command: ["timeout", "-k", "1s", "2s", "/bin/sh", decodeURIComponent(Qt.resolvedUrl("../backends/video-wallpaper").toString().slice(7)), "available", ""]
        running: true
        onExited: (code, status) => {
            root.videoAvailable = code === 0 && status === 0;
            root.videoToolsChecked = true;
            root.requestScan();
        }
    }
    Process {
        id: scanner

        property int revision: 0

        stdout: StdioCollector {
            id: scanOutput
        }
        stderr: StdioCollector {
            id: scanError
        }

        onExited: (exitCode, exitStatus) => {
            if (revision !== root.scanRevision) {
                root.scan();
                return;
            }

            if (exitCode !== 0 || exitStatus !== 0) {
                root.wallpapers = [];
                root.scanMessage = "Cannot scan wallpaper directory";
                console.error("[CardPaper]", scanError.text.trim() || "Wallpaper scan failed");
                return;
            }

            root.wallpapers = scanOutput.text.split("\x00").filter(path => path.length > 0).sort();
            root.scanMessage = root.wallpapers.length ? "" : "No supported wallpaper files";
        }
    }
}
