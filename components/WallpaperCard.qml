pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Io
import "../services/Media.js" as Media

Rectangle {
    id: card

    property real cardHeight: 360
    property real cardRadius: 16
    property real cardRotation: 0
    property real cardWidth: 240
    function animateFavorite(removing, duration) {
        pulse.stop();
        badge.breaking = removing;
        pulse.duration = duration;
        pulse.restart();
    }

    property bool favorite: false
    property bool hovered: false
    property real hoverAmount: hovered ? 1 : 0
    Behavior on hoverAmount { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    readonly property int imageStatus: posterFailed ? Image.Error : thumbnail.status
    readonly property string containerFormat: Media.videoFormat(imagePath)
    readonly property bool video: containerFormat !== ""
    readonly property url previewSource: video ? posterSource : Media.fileUrl(imagePath)
    property string posterSource: ""
    property bool posterFailed: false
    property string imagePath: ""
    property real selectedAmount: 0
    property real selectedScale: 1.2

    color: "#27272f"
    height: cardHeight
    radius: cardRadius
    rotation: cardRotation
    scale: (1 + selectedAmount * (selectedScale - 1)) * (1 + 0.02 * hoverAmount * (1 - selectedAmount))
    width: cardWidth
    z: selectedAmount

    Rectangle {
        anchors.fill: parent
        anchors.bottomMargin: -Math.min(8, card.height * 0.03) - 2 * card.hoverAmount
        radius: card.radius
        color: Qt.rgba(0, 0, 0, 0.26 + 0.24 * card.selectedAmount + 0.1 * card.hoverAmount)
        z: -1
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        radius: card.radius + 4
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.28 * card.selectedAmount)
        visible: card.selectedAmount > 0.01
        z: -1
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: -8
        radius: card.radius + 8
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.1 * card.selectedAmount)
        visible: card.selectedAmount > 0.01
        z: -1
    }

    Image {
        id: thumbnail

        anchors.fill: parent
        asynchronous: true
        cache: true
        fillMode: Image.PreserveAspectCrop
        layer.enabled: true
        source: card.previewSource
        sourceSize.height: Math.max(1, Math.min(2048, Math.ceil(card.cardHeight * 2)))
        sourceSize.width: Math.max(1, Math.min(2048, Math.ceil(card.cardWidth * 2)))

        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: roundedMask
        }
    }
    Process {
        running: card.video
        command: ["timeout", "-k", "1s", "6s", "bash", "-o", "pipefail", "-c",
            'ffmpeg -nostdin -v error -threads 1 -filter_threads 1 -protocol_whitelist file,pipe -f "$2" -i "$1" -map 0:V:0 -vf "scale=480:480:force_original_aspect_ratio=decrease" -frames:v 1 -c:v png -threads 1 -f image2pipe - | base64 -w0',
            "cardpaper-poster", card.imagePath, card.containerFormat]

        stdout: StdioCollector { id: poster }

        onExited: (code, status) => {
            if (code === 0 && status === 0 && poster.text)
                card.posterSource = "data:image/png;base64," + poster.text;
            else
                card.posterFailed = true;
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 10
        width: 26
        height: 26
        radius: 13
        color: "#dc14161d"
        border.width: 1
        border.color: "#33ffffff"
        visible: card.video && card.width >= 70

        Text {
            id: videoLabel

            anchors.centerIn: parent
            color: "white"
            font.pixelSize: 10
            text: "▶"
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.03, 0.04, 0.06, (1 - card.selectedAmount) * (0.16 - 0.12 * card.hoverAmount))
        radius: card.radius
        border.width: card.selectedAmount > 0.5 ? 2 : 1
        border.color: Qt.rgba(0.96, 0.97, 1, 0.14 + 0.74 * card.selectedAmount + 0.2 * card.hoverAmount * (1 - card.selectedAmount))
    }
    Rectangle {
        id: badge
        property real progress: 1
        property bool breaking: false
        readonly property color accent: "#ff6588"
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 10
        visible: card.favorite || pulse.running
        radius: 13
        color: "#dc14161d"
        border.width: 1
        border.color: "#33ffffff"
        width: 26
        height: 26
        opacity: breaking && pulse.running ? Math.min(1, (1 - progress) * 4) : 1

        NumberAnimation {
            id: pulse
            target: badge
            property: "progress"
            from: 0
            to: 1
        }
        Repeater {
            model: 3
            Rectangle {
                required property int index
                readonly property real phase: (badge.progress - index * 0.14) / 0.72
                anchors.centerIn: parent
                width: 12 + 34 * Math.max(0, phase)
                height: width
                radius: width / 2
                color: "transparent"
                border.color: badge.accent
                opacity: pulse.running && phase >= 0 ? Math.max(0, 0.75 * (1 - phase)) : 0
            }
        }
        Canvas {
            id: heart
            anchors.centerIn: parent
            width: 22
            height: 20
            readonly property real split: badge.breaking && pulse.running
                ? Math.min(1, badge.progress * 5) : 0
            scale: pulse.running ? 1 + 0.18 * Math.sin(Math.min(1, badge.progress * 2) * Math.PI) : 1
            onSplitChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.fillStyle = badge.accent;
                for (const left of [true, false]) {
                    ctx.save();
                    ctx.translate(left ? -2 * split : 2 * split, left ? 0 : split);
                    ctx.beginPath();
                    ctx.moveTo(11, 6);
                    if (left)
                        ctx.bezierCurveTo(3, -3, -3, 7, 11, 17);
                    else
                        ctx.bezierCurveTo(19, -3, 25, 7, 11, 17);
                    ctx.lineTo(10, 13);
                    ctx.lineTo(12, 11);
                    ctx.lineTo(10, 9);
                    ctx.closePath();
                    ctx.fill();
                    ctx.restore();
                }
            }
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
