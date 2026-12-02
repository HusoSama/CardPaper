import QtQuick

Item {
    id: carousel

    property int animationDuration: (config.animations?.enabled ?? true) ? (config.animations?.duration ?? 250) : 0
    property int cardHeight: config.cards?.height ?? 360
    property int cardRadius: config.cards?.border_radius ?? 16
    property real cardRotation: config.cards?.rotation ?? 8
    property int cardSpacing: config.cards?.spacing ?? 60
    property int cardWidth: config.cards?.width ?? 240
    property bool closing: false
    property var config: ({})
    property bool initialized: false
    property string originalWallpaper: ""
    property int scrollDelay: config.controls?.scroll_delay ?? 250
    property int selectedIndex: 0
    property real selectedScale: config.cards?.selected_scale ?? 1.2
    property int visibleCount: config.cards?.visible_count ?? 5
    property var wallpapers: []

    signal cancelled
    signal confirmed(string path)
    signal wallpaperSelected(string path)

    function cancelSelection() {
        if (closing || !initialized)
            return;

        closing = true;
        cancelled();
    }
    function confirmSelection() {
        if (closing || !initialized || wallpapers.length === 0)
            return;

        closing = true;
        confirmed(wallpapers[selectedIndex]);
    }
    function getOffset(index) {
        const count = wallpapers.length;

        if (count === 0)
            return 0;

        let offset = index - selectedIndex;

        if (config.general?.loop ?? true) {
            if (offset > count / 2) {
                offset -= count;
            } else if (offset < -count / 2) {
                offset += count;
            }
        }

        return offset;
    }
    function initializeSelection() {
        if (initialized || wallpapers.length === 0 || !originalWallpaper)
            return;

        const index = wallpapers.indexOf(originalWallpaper);

        if (index !== -1) {
            selectedIndex = index;
        }

        initialized = true;
    }
    function next() {
        if (wallpapers.length === 0)
            return;

        if (!(config.general?.loop ?? true) && selectedIndex === wallpapers.length - 1)
            return;

        selectCard((selectedIndex + 1) % wallpapers.length);
    }
    function previous() {
        if (wallpapers.length === 0)
            return;

        if (!(config.general?.loop ?? true) && selectedIndex === 0)
            return;

        selectCard((selectedIndex - 1 + wallpapers.length) % wallpapers.length);
    }
    function selectCard(index) {
        if (closing || !initialized)
            return;
        if (wallpapers.length === 0)
            return;

        if (navigationCooldown.running)
            return;

        if (index === selectedIndex)
            return;

        selectedIndex = index;

        wallpaperSelected(wallpapers[selectedIndex]);

        navigationCooldown.start();
    }

    focus: true

    Component.onCompleted: forceActiveFocus()
    Keys.onEnterPressed: confirmSelection()
    Keys.onEscapePressed: cancelled()
    Keys.onLeftPressed: previous()
    Keys.onReturnPressed: confirmSelection()
    Keys.onRightPressed: next()
    onOriginalWallpaperChanged: initializeSelection()
    onWallpapersChanged: initializeSelection()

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

        delegate: WallpaperCard {
            required property int index
            required property string modelData
            property int offset: carousel.getOffset(index)

            animationDuration: carousel.animationDuration
            cardHeight: carousel.cardHeight
            cardRadius: carousel.cardRadius
            cardRotation: Math.sign(offset) * carousel.cardRotation
            cardWidth: carousel.cardWidth
            imagePath: modelData
            selected: offset === 0
            selectedScale: carousel.selectedScale
            visible: Math.abs(offset) <= Math.floor(carousel.visibleCount / 2)
            x: (carousel.width - width) / 2 + offset * (width + carousel.cardSpacing)
            y: (carousel.height - height) / 2

            Behavior on x {
                NumberAnimation {
                    duration: carousel.animationDuration
                    easing.type: Easing.InOutCubic
                }
            }

            MouseArea {
                anchors.fill: parent

                onClicked: carousel.selectCard(index)
            }
        }
    }
}
