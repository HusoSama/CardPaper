import QtQuick
import Quickshell
import Quickshell.Io
import "ConfigParser.js" as Parser

Item {
    id: root

    property var config: ({})

    FileView {
        id: configFile

        path: Qt.resolvedUrl("../config/cardpaper.conf")
        watchChanges: true

        onFileChanged: reload()
        onLoaded: {
            root.config = Parser.parse(text());
            console.log(JSON.stringify(root.config, null, 2));
        }
    }
}
