import QtQuick
import Quickshell.Io
import "ConfigParser.js" as Parser

Item {
    id: root

    property var config: Parser.validate({})

    FileView {
        id: configFile

        path: Qt.resolvedUrl("../config/cardpaper.conf")
        watchChanges: true

        onFileChanged: reload()
        onLoaded: root.config = Parser.validate(Parser.parse(text()))
    }
}
