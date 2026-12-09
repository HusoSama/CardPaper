pragma ComponentBehavior: Bound

import QtQuick
import "../services/Media.js" as Media

Rectangle {
    id: backdrop

    property string imagePath: ""
    property url videoPoster: ""
    property bool outlined: true
    property color dominantColor: "#16181e"
    readonly property real tintOpacity: 0.90
    readonly property real feather: Math.min(0.25, 72 / Math.max(1, height))

    border.width: outlined ? 1 : 0
    border.color: "#55ffffff"
    gradient: Gradient {
        GradientStop { position: 0; color: backdrop.tint(backdrop.outlined ? backdrop.tintOpacity : 0) }
        GradientStop { position: backdrop.feather; color: backdrop.tint(backdrop.tintOpacity) }
        GradientStop { position: 1 - backdrop.feather; color: backdrop.tint(backdrop.tintOpacity) }
        GradientStop { position: 1; color: backdrop.tint(backdrop.outlined ? backdrop.tintOpacity : 0) }
    }

    function tint(alpha) {
        return Qt.rgba(dominantColor.r, dominantColor.g, dominantColor.b, alpha);
    }

    Behavior on dominantColor {
        ColorAnimation { duration: 180 }
    }

    Canvas {
        id: sampler

        readonly property url source: Media.isVideo(backdrop.imagePath) ? backdrop.videoPoster : Media.fileUrl(backdrop.imagePath)
        property string requestedImage: ""
        width: 64
        height: 64

        function loadSample() {
            if (!available || requestedImage === source.toString())
                return;

            if (requestedImage)
                unloadImage(requestedImage);
            requestedImage = source.toString();
            if (!requestedImage) {
                if (!backdrop.imagePath)
                    backdrop.dominantColor = "#16181e";
                return;
            }
            loadImage(requestedImage, Qt.size(128, 128));
            requestPaint();
        }

        onAvailableChanged: loadSample()
        onSourceChanged: loadSample()
        onImageLoaded: requestPaint()

        onPaint: {
            if (!requestedImage || !isImageLoaded(requestedImage))
                return;

            const context = getContext("2d");
            context.clearRect(0, 0, width, height);
            context.drawImage(requestedImage, 0, 0, width, height);
            const pixels = context.getImageData(0, 0, width, height).data;
            context.clearRect(0, 0, width, height);
            const bins = new Map();
            let dominant = null;

            // Count nearby shades together so small gradients and compression do not split a color.
            for (let i = 0; i < pixels.length; i += 4) {
                const alpha = pixels[i + 3];
                if (!alpha)
                    continue;

                const red = pixels[i];
                const green = pixels[i + 1];
                const blue = pixels[i + 2];
                const key = ((red >> 4) << 8) | ((green >> 4) << 4) | (blue >> 4);
                let bin = bins.get(key);
                if (!bin) {
                    bin = { weight: 0, red: 0, green: 0, blue: 0 };
                    bins.set(key, bin);
                }
                bin.weight += alpha;
                bin.red += red * alpha;
                bin.green += green * alpha;
                bin.blue += blue * alpha;
                if (!dominant || bin.weight > dominant.weight)
                    dominant = bin;
            }

            if (dominant) {
                const total = dominant.weight * 255;
                backdrop.dominantColor = Qt.rgba(dominant.red / total, dominant.green / total, dominant.blue / total, 1);
            }
        }
    }
}
