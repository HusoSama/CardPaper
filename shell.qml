import Quickshell
import Quickshell.Wayland
import QtQuick
import "services"
import "components"

ShellRoot {
    ConfigService {
        id: settings
    }
    WallpaperService {
        id: wallpaperService

        config: settings.config

        onFailed: message => {
            console.error("[CardPaper]", message);
            carousel.closing = false;
        }
        onFinished: Qt.quit()
    }
    PanelWindow {
        id: overlay

        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "cardpaper"
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        implicitHeight: screen.height * (settings.config.appearance.overlay_height / 100)

        anchors {
            left: true
            right: true
        }
        Rectangle {
            anchors.fill: parent
            color: "#40101010"
        }
        Carousel {
            id: carousel

            anchors.fill: parent
            config: settings.config
            queryComplete: wallpaperService.queryComplete
            originalWallpaper: wallpaperService.originalWallpaper
            wallpapers: wallpaperService.wallpapers

            onCancelled: {
                wallpaperService.restoreWallpaper();
            }
            onConfirmed: path => {
                wallpaperService.confirmWallpaper(path);
            }
            onWallpaperSelected: path => {
                if (settings.config.general.live_preview) {
                    wallpaperService.setWallpaper(path);
                }
            }
        }
    }
}
