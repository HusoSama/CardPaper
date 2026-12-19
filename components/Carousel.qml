pragma ComponentBehavior: Bound

import QtQuick
import "../services/ConfigParser.js" as Settings

Item {
    id: carousel

    property int animationDuration: (config.animations?.enabled ?? Settings.defaults.animations.enabled) ? (config.animations?.duration ?? Settings.defaults.animations.duration) : 0
    readonly property int favoriteDuration: animationDuration > 0 ? Math.max(480, Math.min(800, animationDuration * 2)) : 0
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
    property int centerSlot: 0
    property real visualCenter: 0
    property real selectedScale: config.cards?.selected_scale ?? Settings.defaults.cards.selected_scale
    property int visibleCount: config.cards?.visible_count ?? Settings.defaults.cards.visible_count
    readonly property int leftVisible: Math.floor((visibleCount - 1) / 2)
    readonly property int rightVisible: Math.floor(visibleCount / 2)
    property var wallpapers: []
    readonly property real cardFit: {
        const angle = visibleCount > 1 ? Math.min(Math.PI / 2, Math.abs(cardRotation) * Math.PI / 180) : 0;
        const widthAngle = Math.min(angle, Math.atan2(cardHeight, cardWidth));
        const heightAngle = Math.min(angle, Math.atan2(cardWidth, cardHeight));
        const tiltedWidth = cardWidth * Math.cos(widthAngle) + cardHeight * Math.sin(widthAngle);
        const tiltedHeight = cardHeight * Math.cos(heightAngle) + cardWidth * Math.sin(heightAngle);
        const rowWidth = 2 * rightVisible * (cardWidth + cardSpacing) + tiltedWidth;
        const requiredWidth = Math.max(rowWidth, cardWidth * selectedScale);
        const requiredHeight = Math.max(tiltedHeight, cardHeight * selectedScale);
        const horizontalPadding = Math.min(24, width * 0.05);
        const verticalPadding = Math.min(20, height * 0.1);
        return Math.min(1, (width - 2 * horizontalPadding) / requiredWidth,
                        (height - 2 * verticalPadding) / requiredHeight);
    }

    property var favorites: []
    signal favoriteRequested
    signal collectionStep(int step)
    signal editRequested(bool rename)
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
        const offset = index - selectedIndex;
        return loop && count > 0 ? offset - count * Math.ceil(offset / count - 0.5) : offset;
    }
    function resetWindow() {
        slide.stop();
        centerSlot = selectedIndex;
        visualCenter = centerSlot;
        updateWindow();
    }
    function initialIndex() {
        return Math.max(0, wallpapers.indexOf(originalWallpaper));
    }
    function updateSelection() {
        pendingPreview = "";
        const index = wallpapers.indexOf(selectedPath);
        selectedIndex = index >= 0 ? index : initialIndex();
        selectedPath = queryComplete && wallpapers.length > 0 ? wallpapers[selectedIndex] : "";
        resetWindow();
    }
    function next() {
        if (wallpapers.length === 0)
            return;

        if (!loop && selectedIndex === wallpapers.length - 1)
            return;

        selectCard((selectedIndex + 1) % wallpapers.length, 1);
    }
    function previous() {
        if (wallpapers.length === 0)
            return;

        if (!loop && selectedIndex === 0)
            return;

        selectCard((selectedIndex - 1 + wallpapers.length) % wallpapers.length, -1);
    }
    function selectCard(index, distance = getOffset(index)) {
        if (closing || !queryComplete)
            return;
        if (index < 0 || index >= wallpapers.length)
            return;

        if (slide.running)
            return;

        if (index === selectedIndex)
            return;

        const previousCenter = centerSlot;
        selectedPath = wallpapers[index];
        pendingPreview = selectedPath;
        selectedIndex = index;
        centerSlot += distance;

        if (animationDuration > 0) {
            updateWindow(previousCenter);
            slide.to = centerSlot;
            slide.start();
        } else {
            visualCenter = centerSlot;
            updateWindow();
        }
        maybePreview();
    }

    function maybePreview() {
        if (closing || !selectionReady || !pendingPreview || selectedCard.imagePath !== pendingPreview)
            return;

        const path = pendingPreview;
        pendingPreview = "";
        wallpaperSelected(path);
    }

    function updateWindow(previousCenter = centerSlot) {
        const count = wallpapers.length;
        const desired = new Map();
        const first = Math.min(previousCenter, centerSlot) - leftVisible - 1;
        const last = Math.max(previousCenter, centerSlot) + rightVisible + 1;

        // Keep the whole travel range loaded until the slide finishes.
        for (let position = first; count > 0 && position <= last; position++) {
            const index = loop ? (position % count + count) % count : position;
            if (index < 0 || index >= count)
                continue;
            if (loop && previousCenter === centerSlot && position !== centerSlot + getOffset(index))
                continue;
            desired.set(position, { wallpaperIndex: index, position: position, path: wallpapers[index] });
        }

        for (let row = nearby.count - 1; row >= 0; row--) {
            const entry = nearby.get(row);
            if (desired.get(entry.position)?.path === entry.path) {
                desired.delete(entry.position);
            } else {
                nearby.remove(row);
            }
        }
        for (const entry of desired.values())
            nearby.append(entry);

        selectedCard = null;
        for (let row = 0; row < nearby.count; row++) {
            if (nearby.get(row).position === centerSlot) {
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
    Keys.onPressed: event => {
        if (closing)
            return;
        if (event.modifiers === Qt.ControlModifier && event.key === Qt.Key_G) {
            if (!event.isAutoRepeat)
                editRequested(false);
        } else if (event.modifiers !== Qt.NoModifier) {
            return;
        } else if (event.key === Qt.Key_F) {
            if (!event.isAutoRepeat)
                favoriteRequested();
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_W) {
            collectionStep(-1);
        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_S) {
            collectionStep(1);
        } else if (event.key === Qt.Key_F2) {
            editRequested(true);
        } else {
            return;
        }
        event.accepted = true;
    }
    Keys.onEnterPressed: confirmSelection()
    Keys.onEscapePressed: cancelSelection()
    Keys.onLeftPressed: previous()
    Keys.onReturnPressed: confirmSelection()
    Keys.onRightPressed: next()
    onQueryCompleteChanged: updateSelection()
    onWallpapersChanged: updateSelection()
    // Refresh after the visible range bindings settle on a config reload.
    onVisibleCountChanged: Qt.callLater(resetWindow)
    onLoopChanged: Qt.callLater(resetWindow)
    onSelectionReadyChanged: maybePreview()

    NumberAnimation {
        id: slide

        target: carousel
        property: "visualCenter"
        duration: carousel.animationDuration
        easing.type: Easing.OutCubic
        onFinished: carousel.updateWindow()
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
            if (slide.running)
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
            required property int position
            readonly property real offset: position - carousel.visualCenter
            readonly property real emphasis: Math.max(0, 1 - Math.abs(offset))
            readonly property real edgeDistance: Math.max(-carousel.leftVisible - offset, offset - carousel.rightVisible)

            cardHeight: carousel.cardHeight * carousel.cardFit
            cardRadius: carousel.cardRadius * carousel.cardFit
            cardRotation: Math.max(-1, Math.min(1, offset)) * carousel.cardRotation
            cardWidth: carousel.cardWidth * carousel.cardFit
            hovered: pointer.containsMouse && !slide.running
            favorite: carousel.favorites.includes(path)
            imagePath: path
            opacity: Math.max(0, 1 - Math.max(edgeDistance, loopEdgeDistance)) * (hovered ? 1 : 0.58 + 0.42 * emphasis)
            readonly property real loopEdgeDistance: carousel.loop
                ? Math.max(-offset - Math.floor((carousel.wallpapers.length - 1) / 2),
                           offset - Math.floor(carousel.wallpapers.length / 2))
                : 0
            selectedAmount: emphasis
            selectedScale: carousel.selectedScale
            visible: opacity > 0
            x: (carousel.width - width) / 2 + offset * (width + carousel.cardSpacing * carousel.cardFit)
            y: (carousel.height - height) / 2

            MouseArea {
                id: pointer

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: slot.position === carousel.centerSlot ? Qt.ArrowCursor : Qt.PointingHandCursor
                onClicked: carousel.selectCard(slot.wallpaperIndex, slot.position - carousel.centerSlot)
            }
        }
    }
}
