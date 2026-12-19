import QtQuick
import Quickshell.Io
import "AwwwQuery.js" as Query
import "../services/Media.js" as Media

Item {
    id: backend

    property string output: ""
    property string socketNamespace: ""
    property real transitionDuration: 0.35
    property string transitionType: "fade"

    property bool queryComplete: false
    readonly property bool busy: activeRequest !== null || setter.running || saveSelection.running
    property var original: null
    property bool imageQueryComplete: false
    property bool videoQueryComplete: false
    property string originalVideo: ""
    readonly property string originalWallpaper: originalVideo || (original?.image ?? "")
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
        videoQuery.command = videoCommand(3, "query", []);
        videoQuery.running = true;
    }

    function command(seconds, args) {
        return ["/bin/sh", "-c", 'exec timeout -k 1s "$@"', "cardpaper", seconds + "s", "awww"].concat(args);
    }

    function videoCommand(seconds, action, args) {
        const helper = decodeURIComponent(Qt.resolvedUrl("video-wallpaper").toString().slice(7));
        return ["timeout", "-k", "1s", seconds + "s", "/bin/sh", helper, action, sessionOutput].concat(args);
    }

    function finishQuery() {
        if (!imageQueryComplete || !videoQueryComplete)
            return;

        currentWallpaper = originalWallpaper;
        queryComplete = true;
        if (!original && !originalVideo) {
            const details = queryError.text.trim() || "no restorable state for " + sessionOutput;
            failed("awww unavailable: " + details);
        }
    }

    function requestWallpaper(path, confirm) {
        if (!path || cancelling || !queryComplete || (!original && !originalVideo)) {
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

        enqueue({ type: "restore", image: originalWallpaper, color: originalVideo ? "" : original?.color });
    }

    function enqueue(request) {
        if (activeRequest) {
            pendingRequest = request;
            return;
        }

        if (request.image && request.image === currentWallpaper) {
            if (request.type === "confirm")
                remember(request.image);
            else if (request.type === "restore")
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
        setter.command = request.image && Media.isVideo(request.image)
            ? videoCommand(10, "play", [request.image])
            : videoCommand(10, "image", args);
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
            const details = setterError.text.trim() || (exitCode === 124 ? "command timed out" : "wallpaper command exited with code " + exitCode);
            failed((request.type === "restore" ? "Could not restore the original wallpaper: " : "Could not update the wallpaper: ") + details);
        }
        if (success && request.type === "confirm")
            remember(request.image);
        else if (request.type === "restore")
            finished();
    }

    function remember(path) {
        saveSelection.command = videoCommand(3, "remember", [Media.isVideo(path) ? path : ""]);
        saveSelection.running = true;
    }

    Process {
        id: saveSelection
        onExited: (code, status) => {
            if (code === 0 && status === 0)
                backend.finished();
            else
                backend.failed("Could not save the wallpaper selection for the next login.");
        }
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

            backend.imageQueryComplete = true;
            backend.finishQuery();
        }
    }
    Process {
        id: videoQuery

        stdout: StdioCollector { id: videoState }

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && exitStatus === 0)
                backend.originalVideo = videoState.text;
            backend.videoQueryComplete = true;
            backend.finishQuery();
        }
    }
}
