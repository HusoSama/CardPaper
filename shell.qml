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
        WlrLayershell.namespace: "cardpaper-tint"
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        implicitHeight: (screen?.height ?? 0) * (userSettings.config.appearance.overlay_height / 100)

        anchors {
            left: true
            right: true
        }
        Item {
            readonly property var appearance: userSettings.config.appearance
            readonly property real marginScale: {
                const minimumWidth = Math.min(120, parent.width / 2);
                const combinedMargins = appearance.container_left_margin + appearance.container_right_margin;
                return Math.min(1, (parent.width - minimumWidth) / Math.max(1, combinedMargins));
            }

            anchors.fill: parent
            anchors.leftMargin: appearance.container_left_margin * marginScale
            anchors.rightMargin: appearance.container_right_margin * marginScale
            clip: true

            WallpaperBackdrop {
                anchors.fill: parent
                visible: userSettings.config.appearance.background_visible
                imagePath: visible ? carousel.selectedPath : ""
                videoPoster: visible && carousel.selectedCard?.imagePath === carousel.selectedPath
                    ? (carousel.selectedCard?.posterSource ?? "") : ""
                outlined: userSettings.config.appearance.background_border
            }
            Carousel {
                id: carousel

                anchors.fill: parent
                anchors.bottomMargin: selectionDetails.visible ? selectionDetails.height + 10 : 0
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
            Rectangle {
                id: selectionDetails

                readonly property string message: carousel.cancelling ? "Restoring wallpaper…" : (root.backendMessage || wallpaperService.scanMessage || carousel.selectionMessage)
                readonly property string fileName: carousel.selectedPath.split("/").pop() || ""

                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(480, Math.max(0, parent.width - 32))
                height: details.implicitHeight + 18
                color: "#e6191b22"
                border.color: "#35ffffff"
                radius: 12
                visible: parent.height >= 140 && (message !== "" || fileName !== "")

                Column {
                    id: details

                    anchors.centerIn: parent
                    width: Math.max(0, parent.width - 28)
                    spacing: 4

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideMiddle
                        textFormat: Text.PlainText
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: "#f4f5f8"
                        text: selectionDetails.message || selectionDetails.fileName
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        font.pixelSize: 11
                        color: "#bcc1ce"
                        text: carousel.selectionReady && !carousel.closing
                            ? "← → Browse     Enter Apply     Esc Back"
                            : "Esc Back"
                    }
                }
            }
        }
    }
}
