import QtQuick
import QtQuick.Controls

Popup {
    id: editor
    property bool renaming: false
    property var library: []
    property var members: []
    signal saved(string title, var paths)

    function edit(title, paths, rename) {
        renaming = rename;
        nameField.text = title;
        members = paths.slice();
        open();
        nameField.forceActiveFocus();
        nameField.selectAll();
    }
    function save() {
        const title = nameField.text.trim();
        if (title) {
            saved(title, members);
            close();
        }
    }

    anchors.centerIn: parent
    width: Math.min(360, parent.width)
    height: Math.min(300, parent.height)
    modal: true
    focus: true
    padding: 12
    background: Rectangle { color: "#f5191b22"; radius: 12; border.color: "#55ffffff" }
    contentItem: Column {
        spacing: 5
        Label {
            text: editor.renaming ? "Edit collection" : "New collection"
            color: "#f4f5f8"
            font.bold: true
        }
        TextField {
            id: nameField
            width: parent.width
            placeholderText: "Collection name"
            onAccepted: editor.save()
        }
        ListView {
            id: list
            width: parent.width
            height: Math.max(0, parent.height - y - saveButton.implicitHeight - parent.spacing)
            clip: true
            model: editor.library
            delegate: CheckBox {
                required property string modelData
                width: list.width
                text: modelData.split("/").pop()
                contentItem: Text {
                    leftPadding: parent.indicator.width + 8
                    text: parent.text
                    color: "#f4f5f8"
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideMiddle
                }
                checked: editor.members.includes(modelData)
                onToggled: editor.members = checked ? editor.members.concat([modelData])
                    : editor.members.filter(path => path !== modelData)
            }
        }
        Button {
            id: saveButton
            text: "Save"
            enabled: nameField.text.trim().length > 0
            onClicked: editor.save()
        }
    }
}
