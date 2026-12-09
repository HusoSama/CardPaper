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
    property bool hovered: false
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
    scale: 1 + selectedAmount * (selectedScale - 1)
    width: cardWidth
    z: selectedAmount

    Rectangle {
        anchors.fill: parent
        anchors.bottomMargin: -Math.min(4, card.height * 0.02)
        radius: card.radius
        color: "#45000000"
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
        anchors.margins: 9
        width: videoLabel.implicitWidth + 12
        height: videoLabel.implicitHeight + 6
        radius: 5
        color: "#d216181e"
        visible: card.video && card.width >= 70

        Text {
            id: videoLabel

            anchors.centerIn: parent
            color: "white"
            text: "Video"
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.03, 0.04, 0.06, (1 - card.selectedAmount) * (card.hovered ? 0.04 : 0.13))
        radius: card.radius
        border.width: Math.min(1.5, card.width * 0.025)
        border.color: Qt.rgba(0.93, 0.96, 1, 0.18 + 0.48 * card.selectedAmount + 0.18 * (card.hovered ? 1 - card.selectedAmount : 0))
    }
    Rectangle {
        id: roundedMask

        anchors.fill: parent
        layer.enabled: true
        radius: card.cardRadius
        visible: false
    }
}
