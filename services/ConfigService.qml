import QtQuick
import Quickshell
import Quickshell.Io
import "ConfigParser.js" as Parser

Item {
    id: root

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME").startsWith("/")
        ? Quickshell.env("XDG_CONFIG_HOME") : Quickshell.env("HOME") + "/.config"
    property var config: Parser.validate({})
    property var bundledConfig: Parser.validate({})
    property var userConfig: null
    property bool userFileRead: false
    property bool bundledFileRead: false
    readonly property bool ready: userFileRead && (userConfig !== null || bundledFileRead)

    function publish() {
        config = userConfig ?? bundledConfig;
    }

    FileView {
        path: Qt.resolvedUrl("../config/cardpaper.conf")
        onLoaded: {
            root.bundledConfig = Parser.validate(Parser.parse(text()));
            root.publish();
            root.bundledFileRead = true;
        }
        onLoadFailed: root.bundledFileRead = true
    }

    FileView {
        path: root.configHome + "/cardpaper/cardpaper.conf"
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: {
            root.userConfig = Parser.validate(Parser.parse(text()));
            root.publish();
            root.userFileRead = true;
        }
        onLoadFailed: {
            root.userConfig = null;
            root.publish();
            root.userFileRead = true;
        }
    }
}
