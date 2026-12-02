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
    property bool closing: false
    property var config: ({})
    property bool queryComplete: false
    property string selectedPath: ""
    property string originalWallpaper: ""
    property int scrollDelay: config.controls?.scroll_delay ?? Settings.defaults.controls.scroll_delay
    property int selectedIndex: 0
    property real selectedScale: config.cards?.selected_scale ?? Settings.defaults.cards.selected_scale
    property int visibleCount: config.cards?.visible_count ?? Settings.defaults.cards.visible_count
    property var wallpapers: []

    signal cancelled
    signal confirmed(string path)
    signal wallpaperSelected(string path)

    function cancelSelection() {
        if (closing)
            return;

        closing = true;
        cancelled();
    }
    function confirmSelection() {
        if (closing || !queryComplete || !selectedPath)
            return;

        closing = true;
        confirmed(selectedPath);
    }
    function getOffset(index) {
        const count = wallpapers.length;

        if (count === 0)
            return 0;

        let offset = index - selectedIndex;

        if (config.general?.loop ?? Settings.defaults.general.loop) {
            if (offset > count / 2) {
                offset -= count;
            } else if (offset < -count / 2) {
                offset += count;
            }
        }

        return offset;
    }
    function updateSelection() {
        const path = selectedPath || originalWallpaper;
        const index = wallpapers.indexOf(path);
        selectedIndex = index >= 0 ? index : Math.max(0, Math.min(selectedIndex, wallpapers.length - 1));
        selectedPath = queryComplete && wallpapers.length > 0 ? wallpapers[selectedIndex] : "";
    }
    function next() {
        if (wallpapers.length === 0)
            return;

        if (!(config.general?.loop ?? Settings.defaults.general.loop) && selectedIndex === wallpapers.length - 1)
            return;

        selectCard((selectedIndex + 1) % wallpapers.length);
    }
    function previous() {
        if (wallpapers.length === 0)
            return;

        if (!(config.general?.loop ?? Settings.defaults.general.loop) && selectedIndex === 0)
            return;

        selectCard((selectedIndex - 1 + wallpapers.length) % wallpapers.length);
    }
    function selectCard(index) {
        if (closing || !queryComplete)
            return;
        if (wallpapers.length === 0)
            return;

        if (navigationCooldown.running)
            return;

        if (index === selectedIndex)
            return;

        selectedIndex = index;

        selectedPath = wallpapers[selectedIndex];
        wallpaperSelected(selectedPath);

        navigationCooldown.start();
    }

    focus: true

    Component.onCompleted: forceActiveFocus()
    Keys.onEnterPressed: confirmSelection()
    Keys.onEscapePressed: cancelSelection()
    Keys.onLeftPressed: previous()
    Keys.onReturnPressed: confirmSelection()
    Keys.onRightPressed: next()
    onQueryCompleteChanged: updateSelection()
    onWallpapersChanged: updateSelection()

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
            if (event.angleDelta.y === 0)
                return;

            if (event.angleDelta.y > 0) {
                carousel.previous();
            } else {
                carousel.next();
            }

            scrollCooldown.start();
        }
    }
    Repeater {
        model: carousel.wallpapers

        delegate: Loader {
            id: slot

            required property int index
            required property string modelData
            readonly property int offset: carousel.getOffset(index)
            readonly property int leftCount: Math.floor((carousel.visibleCount - 1) / 2)
            readonly property int rightCount: Math.floor(carousel.visibleCount / 2)

            active: offset >= -leftCount - 1 && offset <= rightCount + 1
            visible: offset >= -leftCount && offset <= rightCount
            width: carousel.cardWidth
            height: carousel.cardHeight
            x: (carousel.width - width) / 2 + offset * (width + carousel.cardSpacing)
            y: (carousel.height - height) / 2
            z: offset === 0 ? 10 : 1

            Behavior on x {
                NumberAnimation {
                    duration: carousel.animationDuration
                    easing.type: Easing.InOutCubic
                }
            }

            sourceComponent: WallpaperCard {
                animationDuration: carousel.animationDuration
                cardHeight: carousel.cardHeight
                cardRadius: carousel.cardRadius
                cardRotation: Math.sign(slot.offset) * carousel.cardRotation
                cardWidth: carousel.cardWidth
                imagePath: slot.modelData
                selected: slot.offset === 0
                selectedScale: carousel.selectedScale

                MouseArea {
                    anchors.fill: parent

                    onClicked: carousel.selectCard(slot.index)
                }
            }
        }
    }
}
