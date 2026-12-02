import Quickshell
import Quickshell.Wayland
import QtQuick
import "services"
import "components"

ShellRoot {
    id: root

    property bool sessionStarted: false
    property string backendMessage: ""
    property string targetOutput: ""
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === targetOutput) ?? null

    function startSession() {
        if (!sessionStarted && targetScreen && userSettings.ready) {
            sessionStarted = true;
            wallpaperService.startSession();
        }
    }

    onTargetScreenChanged: {
        if (targetScreen)
            startSession();
        else if (sessionStarted)
            wallpaperService.restoreWallpaper();
    }

    Component.onCompleted: {
        if (!Quickshell.screens.length) {
            console.error("[CardPaper] No Wayland screen available");
            Qt.exit(1);
            return;
        }
        targetOutput = Quickshell.screens[0].name;
        startSession();
    }

    ConfigService {
        id: userSettings
        onReadyChanged: root.startSession()
    }

    WallpaperService {
        id: wallpaperService

        config: userSettings.config
        output: root.targetOutput

        onFailed: message => {
            console.error("[CardPaper]", message);
            root.backendMessage = message;
            if (!carousel.cancelling)
                carousel.closing = false;
        }
        onFinished: Qt.quit()
    }

    PanelWindow {
        id: overlay

        screen: root.targetScreen
        visible: root.targetScreen !== null
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "cardpaper"
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        implicitHeight: (screen?.height ?? 0) * (userSettings.config.appearance.overlay_height / 100)

        anchors {
            left: true
            right: true
        }
        Rectangle {
            anchors.fill: parent
            color: "#40101010"
        }
        Carousel {
            id: carousel

            anchors.fill: parent
            config: userSettings.config
            queryComplete: wallpaperService.queryComplete
            originalWallpaper: wallpaperService.originalWallpaper
            wallpapers: wallpaperService.wallpapers

            onCancelled: wallpaperService.restoreWallpaper()
            onConfirmed: path => wallpaperService.confirmWallpaper(path)
            onWallpaperSelected: path => {
                root.backendMessage = "";
                if (userSettings.config.general.live_preview)
                    wallpaperService.setWallpaper(path);
            }
        }
        Text {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            bottomPadding: 8
            width: Math.min(implicitWidth, parent.width - 24)
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: "white"
            style: Text.Outline
            text: carousel.cancelling ? "Restoring wallpaper…" : (root.backendMessage || wallpaperService.scanMessage || carousel.selectionMessage)
            visible: text !== ""
        }
    }
}
