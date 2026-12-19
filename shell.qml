import Quickshell
import Quickshell.Wayland
import QtQuick
import QtCore
import "services"
import "services/Media.js" as Media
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
    readonly property int collectionCount: collection < 0 ? favorites.length
        : collection === 0 ? wallpaperService.wallpapers.length
        : (groups[collection - 1]?.paths?.length ?? 0)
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
        readonly property real headingSpace: 42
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

            Rectangle {
                id: heading

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.top
                anchors.bottomMargin: 8
                width: Math.min(parent.width, headingRow.implicitWidth + 28)
                height: 32
                radius: height / 2
                color: "#d912141b"
                border.width: 1
                border.color: "#2effffff"
                opacity: 0
                transform: Translate {
                    id: headingSlide
                    y: -8
                    Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                }
                Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Component.onCompleted: {
                    heading.opacity = 1;
                    headingSlide.y = 0;
                }

                Row {
                    id: headingRow

                    anchors.centerIn: parent
                    spacing: 10

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "COLLECTION"
                        color: "#aeb4c2"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.4
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: 3
                        radius: 1.5
                        color: "#6f7686"
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 300)
                        text: root.collectionName
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: "#f6f7fb"
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: countLabel.implicitWidth + 14
                        height: 20
                        radius: 10
                        color: "#1cffffff"
                        border.width: 1
                        border.color: "#2bffffff"

                        Text {
                            id: countLabel

                            anchors.centerIn: parent
                            text: root.collectionCount + (root.collectionCount === 1 ? " wallpaper" : " wallpapers")
                            color: "#d7dbe4"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }
                }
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
            Rectangle {
                anchors.fill: parent
                visible: userSettings.config.appearance.background_visible
                gradient: Gradient {
                    GradientStop { position: 0; color: "#00000000" }
                    GradientStop { position: 0.74; color: "#00000000" }
                    GradientStop { position: 1; color: "#66000000" }
                }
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
                id: applyOverlay

                anchors.centerIn: parent
                width: 62
                height: 62
                radius: 31
                color: "#e612141b"
                border.width: 1
                border.color: "#3dffffff"
                visible: selectionDetails.busyClosing
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                Spinner {
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    strokeWidth: 2.2
                    color: "#f6f7fb"
                }
            }
            Rectangle {
                id: selectionDetails

                readonly property bool busyClosing: carousel.closing && wallpaperService.applying
                readonly property bool showSpinner: busyClosing || wallpaperService.applying
                readonly property string message: carousel.cancelling ? "Restoring wallpaper…" : (carousel.closing ? "Applying wallpaper…" : (root.backendMessage || wallpaperService.scanMessage || carousel.selectionMessage || (!carousel.wallpapers.length ? "Collection is empty" : "")))
                readonly property string fileName: carousel.selectedPath.split("/").pop() || ""
                readonly property bool hasFile: message === "" && fileName !== ""
                readonly property bool isVideo: hasFile && Media.videoFormat(carousel.selectedPath) !== ""
                readonly property var hints: {
                    if (carousel.closing)
                        return [{ keys: "Esc", label: "Back" }];
                    const items = [];
                    if (carousel.selectedPath) {
                        items.push({ keys: "← →", label: "Browse" });
                        items.push({ keys: "↑ ↓", label: "Collections" });
                        items.push({ keys: "F", label: root.favorites.includes(carousel.selectedPath)
                            ? "Remove favorite" : "Add favorite" });
                        if (carousel.selectionReady)
                            items.push({ keys: "Enter", label: "Apply" });
                    } else {
                        items.push({ keys: "↑ ↓", label: "Collections" });
                    }
                    items.push({ keys: "Esc", label: "Back" });
                    return items;
                }

                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(680, Math.max(0, parent.width - 32))
                height: details.implicitHeight + 26
                color: "#e612141b"
                border.color: "#33ffffff"
                border.width: 1
                radius: 16
                visible: parent.height >= 150 && (message !== "" || fileName !== "")
                opacity: visible ? 1 : 0
                transform: Translate {
                    id: detailsSlide
                    y: selectionDetails.visible ? 0 : 8
                    Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                }
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                Column {
                    id: details

                    anchors.centerIn: parent
                    width: Math.max(0, parent.width - 36)
                    spacing: 10

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 9

                        Spinner {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: selectionDetails.showSpinner
                            width: 13
                            height: 13
                            strokeWidth: 1.6
                            color: "#f6f7fb"
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: selectionDetails.hasFile
                            width: typeLabel.implicitWidth + 16
                            height: 22
                            radius: 11
                            color: "#1fffffff"
                            border.width: 1
                            border.color: "#33ffffff"

                            Text {
                                id: typeLabel

                                anchors.centerIn: parent
                                text: selectionDetails.isVideo ? "VIDEO" : "IMAGE"
                                color: "#e3e6ee"
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.2
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 540)
                            elide: Text.ElideMiddle
                            textFormat: Text.PlainText
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            color: selectionDetails.message ? "#ffd9a8" : "#f6f7fb"
                            text: selectionDetails.message || selectionDetails.fileName
                        }
                    }
                    Rectangle {
                        width: parent.width
                        height: 1
                        color: "#1fffffff"
                        visible: selectionDetails.hints.length > 0
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 16

                        Repeater {
                            model: selectionDetails.hints

                            Row {
                                id: hint

                                required property var modelData
                                spacing: 6

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: keyText.implicitWidth + 12
                                    height: 20
                                    radius: 5
                                    color: "#21ffffff"
                                    border.width: 1
                                    border.color: "#38ffffff"

                                    Text {
                                        id: keyText

                                        anchors.centerIn: parent
                                        text: hint.modelData.keys
                                        color: "#f0f2f7"
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: hint.modelData.label
                                    color: "#c3c8d4"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
