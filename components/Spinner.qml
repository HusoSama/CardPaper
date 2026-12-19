import QtQuick

Item {
    id: spinner

    property color color: "#f6f7fb"
    property real strokeWidth: 2
    implicitHeight: 18
    implicitWidth: 18

    Canvas {
        id: ring

        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const radius = Math.max(1, Math.min(width, height) / 2 - spinner.strokeWidth);
            const cx = width / 2;
            const cy = height / 2;
            ctx.lineWidth = spinner.strokeWidth;
            ctx.lineCap = "round";
            ctx.strokeStyle = Qt.rgba(spinner.color.r, spinner.color.g, spinner.color.b, 0.22);
            ctx.beginPath();
            ctx.arc(cx, cy, radius, 0, Math.PI * 2);
            ctx.stroke();
            ctx.strokeStyle = spinner.color;
            ctx.beginPath();
            ctx.arc(cx, cy, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 0.55);
            ctx.stroke();
        }
    }
    RotationAnimator {
        target: ring
        from: 0
        to: 360
        duration: 850
        loops: Animation.Infinite
        running: spinner.visible
    }
}
