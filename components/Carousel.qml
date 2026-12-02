pragma ComponentBehavior: Bound

import QtQuick
import "../services/ConfigParser.js" as Settings

Item {
    id: carousel

    property int animationDuration: (config.animations?.enabled ?? Settings.defaults.animations.enabled) ? (config.animations?.duration ?? Settings.defaults.animations.duration) : 0
    property int cardHeight: config.cards?.height ?? Settings.defaults.cards.height
    property int cardRadius: config.cards?.border_radius ?? Settings.defaults.cards.border_radius
    property real cardRotation: config.cards?.rotation ?? Settings.defaults.cards.rotation
    property int cardSpacing: config.cards?.spacing ?? Settings.defaults.cards.spacing
    property int cardWidth: config.cards?.width ?? Settings.defaults.cards.width
    property bool cancelling: false
    property bool closing: false
    property bool loop: config.general?.loop ?? Settings.defaults.general.loop
    property string pendingPreview: ""
    property WallpaperCard selectedCard: null
    readonly property bool selectionReady: selectedCard?.imageStatus === Image.Ready
    readonly property string selectionMessage: selectedCard?.imageStatus === Image.Error ? "Cannot decode this wallpaper" : ""
    property var config: ({})
    property bool queryComplete: false
    property string selectedPath: ""
    property string originalWallpaper: ""
    property int scrollDelay: config.controls?.scroll_delay ?? Settings.defaults.controls.scroll_delay
    property int selectedIndex: 0
    property real selectedScale: config.cards?.selected_scale ?? Settings.defaults.cards.selected_scale
    property int visibleCount: config.cards?.visible_count ?? Settings.defaults.cards.visible_count
    readonly property int leftVisible: Math.floor((visibleCount - 1) / 2)
    readonly property int rightVisible: Math.floor(visibleCount / 2)
    property var wallpapers: []

    signal cancelled
    signal confirmed(string path)
    signal wallpaperSelected(string path)

    function cancelSelection() {
        if (cancelling)
            return;

        cancelling = true;
        closing = true;
        pendingPreview = "";
        cancelled();
    }
    function confirmSelection() {
        if (closing || !queryComplete || !selectionReady)
            return;

        closing = true;
        confirmed(selectedPath);
    }
    function getOffset(index) {
        const count = wallpapers.length;

        if (count === 0)
            return 0;

        let offset = index - selectedIndex;

        if (loop) {
            if (offset > count / 2) {
                offset -= count;
            } else if (offset <= -count / 2) {
                offset += count;
            }
        }

        return offset;
    }
    function updateSelection() {
        pendingPreview = "";
        const path = selectedPath || originalWallpaper;
        const index = wallpapers.indexOf(path);
        selectedIndex = index >= 0 ? index : Math.max(0, Math.min(selectedIndex, wallpapers.length - 1));
        selectedPath = queryComplete && wallpapers.length > 0 ? wallpapers[selectedIndex] : "";
        updateWindow();
    }
    function next() {
        if (wallpapers.length === 0)
            return;

        if (!loop && selectedIndex === wallpapers.length - 1)
            return;

        selectCard((selectedIndex + 1) % wallpapers.length);
    }
    function previous() {
        if (wallpapers.length === 0)
            return;

        if (!loop && selectedIndex === 0)
            return;

        selectCard((selectedIndex - 1 + wallpapers.length) % wallpapers.length);
    }
    function selectCard(index) {
        if (closing || !queryComplete)
            return;
        if (index < 0 || index >= wallpapers.length)
            return;

        if (navigationCooldown.running)
            return;

        if (index === selectedIndex)
            return;

        selectedPath = wallpapers[index];
        pendingPreview = selectedPath;
        selectedIndex = index;
        updateWindow();
        maybePreview();
        if (animationDuration > 0)
            navigationCooldown.start();
    }

    function maybePreview() {
        if (closing || !selectionReady || !pendingPreview || selectedCard.imagePath !== pendingPreview)
            return;

        const path = pendingPreview;
        pendingPreview = "";
        wallpaperSelected(path);
    }

    function updateWindow() {
        const count = wallpapers.length;
        const desired = new Map();

        for (let offset = -leftVisible - 1; count > 0 && offset <= rightVisible + 1; offset++) {
            const candidate = selectedIndex + offset;
            const index = loop ? (candidate % count + count) % count : candidate;
            if (index >= 0 && index < count)
                desired.set(index, wallpapers[index]);
        }

        // Retain delegates that stay in range so their position animations survive.
        for (let row = nearby.count - 1; row >= 0; row--) {
            const entry = nearby.get(row);
            if (desired.get(entry.wallpaperIndex) === entry.path) {
                desired.delete(entry.wallpaperIndex);
            } else {
                nearby.remove(row);
            }
        }
        for (const [index, path] of desired)
            nearby.append({ wallpaperIndex: index, path: path });

        selectedCard = null;
        for (let row = 0; row < nearby.count; row++) {
            if (nearby.get(row).wallpaperIndex === selectedIndex) {
                selectedCard = cards.itemAt(row);
                break;
            }
        }
    }

    focus: true

    Component.onCompleted: {
        updateSelection();
        forceActiveFocus();
    }
    Keys.onEnterPressed: confirmSelection()
    Keys.onEscapePressed: cancelSelection()
    Keys.onLeftPressed: previous()
    Keys.onReturnPressed: confirmSelection()
    Keys.onRightPressed: next()
    onQueryCompleteChanged: updateSelection()
    onWallpapersChanged: updateSelection()
    onVisibleCountChanged: updateWindow()
    onLoopChanged: updateWindow()
    onSelectionReadyChanged: maybePreview()

    Timer {
        id: navigationCooldown

        interval: Math.max(1, carousel.animationDuration)
        repeat: false
    }
    Timer {
        id: scrollCooldown

        interval: carousel.scrollDelay
        repeat: false
    }
    MouseArea {
        acceptedButtons: Qt.NoButton
        anchors.fill: parent
        z: 100

        onWheel: event => {
            event.accepted = true;

            if (scrollCooldown.running)
                return;
            if (navigationCooldown.running)
                return;
            const delta = event.angleDelta.y || event.pixelDelta.y;
            if (delta === 0)
                return;

            if (delta > 0) {
                carousel.previous();
            } else {
                carousel.next();
            }

            if (carousel.scrollDelay > 0)
                scrollCooldown.start();
        }
    }
    ListModel {
        id: nearby
    }

    Repeater {
        id: cards

        model: nearby

        delegate: WallpaperCard {
            id: slot

            required property int wallpaperIndex
            required property string path
            readonly property int offset: carousel.getOffset(wallpaperIndex)
            readonly property real step: width + carousel.cardSpacing
            readonly property real targetX: (carousel.width - width) / 2 + offset * step
            property bool positioned: false

            animationDuration: carousel.animationDuration
            cardHeight: carousel.cardHeight
            cardRadius: carousel.cardRadius
            cardRotation: Math.sign(offset) * carousel.cardRotation
            cardWidth: carousel.cardWidth
            imagePath: path
            selected: offset === 0
            selectedScale: carousel.selectedScale
            visible: offset >= -carousel.leftVisible && offset <= carousel.rightVisible
            y: (carousel.height - height) / 2

            Component.onCompleted: {
                x = targetX;
                positioned = true;
            }
            onTargetXChanged: {
                if (!positioned)
                    return;

                movement.stop();
                const wraps = carousel.loop && Math.abs(targetX - x) > step * carousel.wallpapers.length / 2;
                if (wraps || !visible || animationDuration === 0) {
                    x = targetX;
                } else {
                    movement.to = targetX;
                    movement.start();
                }
            }

            NumberAnimation {
                id: movement

                target: slot
                property: "x"
                duration: slot.animationDuration
                easing.type: Easing.InOutCubic
            }

            MouseArea {
                anchors.fill: parent
                onClicked: carousel.selectCard(slot.wallpaperIndex)
            }
        }
    }
}
