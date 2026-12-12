import Quickshell
import Quickshell.Wayland
import QtQuick
import QtCore
import "services"
import "components"

ShellRoot {
    id: root

    property bool sessionStarted: false
    property string backendMessage: ""
    property string targetOutput: ""
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === targetOutput) ?? null

    // The library is the starting view, between favorites and user collections.
    property int collection: 0
    property var favorites: []
    property var groups: []
    readonly property string collectionName: collection < 0 ? "Favoriler"
        : collection === 0 ? "All wallpapers" : groups[collection - 1].name
    Settings {
        id: storage
        location: Qt.resolvedUrl("file://" + (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")).split("/").map(encodeURIComponent).join("/") + "/cardpaper/collections.ini")
    }

    property string departingFavorite: ""
    Timer {
        id: removalDelay
        interval: carousel.favoriteDuration
        onTriggered: root.departingFavorite = ""
    }

    function toggleFavorite() {
        const path = carousel.selectedPath;
        if (!path)
            return;
        const removing = favorites.includes(path);
        removalDelay.stop();
        if (removing && collection < 0 && carousel.favoriteDuration > 0) {
            departingFavorite = path;
            removalDelay.start();
        }
        if (carousel.selectedCard && carousel.favoriteDuration > 0)
            carousel.selectedCard.animateFavorite(removing, carousel.favoriteDuration);
        favorites = removing ? favorites.filter(item => item !== path) : favorites.concat([path]);
        if (!removalDelay.running)
            departingFavorite = "";
        storage.setValue("favorites", JSON.stringify(favorites));
        storage.sync();
    }
    function navigate(step) {
        if (step > 0 && collection === 0 && !groups.length) {
            openEditor(false);
            return;
        }
        const next = Math.max(-1, Math.min(groups.length, collection + step));
        if (next === collection)
            return;
        collection = next;
        departingFavorite = "";
        if (carousel.animationDuration > 0) {
            collectionEntrance.from = step * 14;
            collectionEntrance.restart();
        }
    }
    function openEditor(rename) {
        if (rename && collection <= 0)
            return;
        const group = rename ? groups[collection - 1] : null;
        editor.edit(group?.name ?? "", group?.paths ?? (carousel.selectedPath ? [carousel.selectedPath] : []), rename);
    }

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
        favorites = JSON.parse(storage.value("favorites", "[]"));
        groups = JSON.parse(storage.value("groups", "[]"));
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
        readonly property real headingSpace: 30
        implicitHeight: Math.min(screen?.height ?? 0, (screen?.height ?? 0) * (userSettings.config.appearance.overlay_height / 100) + 2 * headingSpace)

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

            anchors.topMargin: overlay.headingSpace
            anchors.bottomMargin: overlay.headingSpace
            clip: false

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.top
                anchors.bottomMargin: 4
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.collectionName
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: "#f4f5f8"
                style: Text.Outline
                styleColor: "#191b22"
                font.weight: Font.DemiBold
            }
            CollectionEditor {
                id: editor
                library: wallpaperService.wallpapers
                onClosed: carousel.forceActiveFocus()
                onSaved: (title, paths) => {
                    const next = root.groups.slice();
                    const index = renaming ? root.collection - 1 : next.length;
                    next[index] = { name: title, paths: paths };
                    root.groups = next;
                    storage.setValue("groups", JSON.stringify(next));
                    storage.sync();
                    root.collection = index + 1;
                }
            }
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
                clip: true
                transform: Translate { id: collectionOffset }
                NumberAnimation {
                    id: collectionEntrance
                    target: collectionOffset
                    property: "y"
                    to: 0
                    duration: carousel.animationDuration
                    easing.type: Easing.OutCubic
                }
                favorites: root.favorites
                wallpapers: {
                    const library = wallpaperService.wallpapers;
                    if (root.collection === 0)
                        return library;
                    const paths = new Set(root.collection < 0 ? root.favorites : root.groups[root.collection - 1].paths);
                    return library.filter(path => paths.has(path) || (root.collection < 0 && path === root.departingFavorite));
                }
                onFavoriteRequested: root.toggleFavorite()
                onCollectionStep: step => root.navigate(step)
                onEditRequested: rename => root.openEditor(rename)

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

                readonly property string message: carousel.cancelling ? "Restoring wallpaper…" : (root.backendMessage || wallpaperService.scanMessage || carousel.selectionMessage || (!carousel.wallpapers.length ? "Collection is empty" : ""))
                readonly property string fileName: carousel.selectedPath.split("/").pop() || ""

                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(560, Math.max(0, parent.width - 32))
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
                        wrapMode: Text.Wrap
                        font.pixelSize: 11
                        color: "#bcc1ce"
                        text: {
                            if (carousel.closing)
                                return "Esc Back";
                            const hints = ["↑ ↓ Collections"];
                            if (carousel.selectedPath) {
                                hints.unshift("← → Browse");
                                hints.push(root.favorites.includes(carousel.selectedPath)
                                    ? "F Remove from favorites" : "F Add to favorites");
                                if (carousel.selectionReady)
                                    hints.push("Enter Apply");
                            }
                            return hints.concat(["Esc Back"]).join("     ");
                        }
                    }
                }
            }
        }
    }
}
