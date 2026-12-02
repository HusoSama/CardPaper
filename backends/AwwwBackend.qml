import QtQuick
import Quickshell.Io
import "AwwwQuery.js" as Query

Item {
    id: backend

    property string output: ""
    property string socketNamespace: ""
    property real transitionDuration: 0.35
    property string transitionType: "fade"

    property bool queryComplete: false
    property var original: null
    readonly property string originalWallpaper: original?.image ?? ""
    property string sessionOutput: ""
    property string sessionNamespace: ""
    property string currentWallpaper: ""
    property bool wallpaperMayHaveChanged: false
    property bool cancelling: false
    property var activeRequest: null
    property var pendingRequest: null

    signal failed(string message)
    signal finished

    function startSession() {
        sessionOutput = output;
        sessionNamespace = socketNamespace;
        if (!sessionOutput || sessionOutput.includes(",")) {
            queryComplete = true;
            failed("No usable Wayland output for CardPaper");
            return;
        }
        queryProcess.command = command(3, ["query", "--json", "--namespace", sessionNamespace]);
        queryProcess.running = true;
    }

    function command(seconds, args) {
        return ["/bin/sh", "-c", 'exec timeout -k 1s "$@"', "cardpaper", seconds + "s", "awww"].concat(args);
    }

    function requestWallpaper(path, confirm) {
        if (!path || cancelling || !queryComplete || !original) {
            if (confirm)
                failed("Cannot update wallpaper without a restorable awww state on " + sessionOutput);
            return;
        }
        enqueue({ type: confirm ? "confirm" : "preview", image: path });
    }

    function restoreWallpaper() {
        if (cancelling)
            return;

        cancelling = true;
        pendingRequest = null;
        if (!wallpaperMayHaveChanged) {
            finished();
            return;
        }

        enqueue({ type: "restore", image: original.image, color: original.color });
    }

    function enqueue(request) {
        if (activeRequest) {
            pendingRequest = request;
            return;
        }

        if (request.image && request.image === currentWallpaper) {
            if (request.type !== "preview")
                finished();
            return;
        }

        activeRequest = request;
        const target = ["--namespace", sessionNamespace, "--outputs", sessionOutput];
        const args = request.color
            ? ["clear"].concat(target, [request.color])
            : ["img"].concat(target, ["--transition-type", request.type === "restore" ? "none" : transitionType,
                  "--transition-duration", String(transitionDuration), "--", request.image]);
        wallpaperMayHaveChanged = true;
        setter.command = command(10, args);
        setter.running = true;
    }

    function finishUpdate(exitCode, exitStatus) {
        const request = activeRequest;
        activeRequest = null;
        const success = exitCode === 0 && exitStatus === 0;
        currentWallpaper = success ? (request.image ?? "") : "";

        if (pendingRequest) {
            const next = pendingRequest;
            pendingRequest = null;
            enqueue(next);
            return;
        }

        if (!success) {
            const details = setterError.text.trim() || (exitCode === 124 ? "command timed out" : "awww exited with code " + exitCode);
            failed((request.type === "restore" ? "Could not restore the original wallpaper: " : "Could not update the wallpaper: ") + details);
        }
        if (request.type === "restore" || (success && request.type === "confirm"))
            finished();
    }

    Process {
        id: setter

        stderr: StdioCollector { id: setterError }

        onExited: (exitCode, exitStatus) => backend.finishUpdate(exitCode, exitStatus)
    }
    Process {
        id: queryProcess

        stdout: StdioCollector { id: queryOutput }
        stderr: StdioCollector { id: queryError }

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && exitStatus === 0)
                backend.original = Query.findOutput(queryOutput.text, backend.sessionOutput);

            backend.currentWallpaper = backend.originalWallpaper;
            backend.queryComplete = true;
            if (!backend.original) {
                const details = queryError.text.trim() || (exitCode === 124 ? "query timed out" : "no restorable state for " + backend.sessionOutput);
                backend.failed("awww unavailable: " + details);
            }
        }
    }
}
