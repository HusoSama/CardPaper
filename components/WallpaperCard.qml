pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

Rectangle {
    id: card

    property int animationDuration: 250
    property int cardHeight: 360
    property int cardRadius: 16
    property real cardRotation: 0
    property int cardWidth: 240
    readonly property int imageStatus: thumbnail.status
    property string imagePath: ""
    property bool selected: false
    property real selectedScale: 1.2

    color: "#27272f"
    height: cardHeight
    radius: cardRadius
    rotation: selected ? 0 : cardRotation
    scale: selected ? selectedScale : 1
    width: cardWidth
    z: selected ? 10 : 1

    Behavior on rotation {
        NumberAnimation {
            duration: card.animationDuration
            easing.type: Easing.InOutCubic
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: card.animationDuration
            easing.type: Easing.InOutCubic
        }
    }

    Image {
        id: thumbnail

        anchors.fill: parent
        asynchronous: true
        cache: true
        fillMode: Image.PreserveAspectCrop
        layer.enabled: true
        source: card.imagePath ? "file://" + card.imagePath.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize.height: Math.min(2048, card.cardHeight * 2)
        sourceSize.width: Math.min(2048, card.cardWidth * 2)

        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: roundedMask
        }
    }
    Rectangle {
        id: roundedMask

        anchors.fill: parent
        layer.enabled: true
        radius: card.cardRadius
        visible: false
    }
}
