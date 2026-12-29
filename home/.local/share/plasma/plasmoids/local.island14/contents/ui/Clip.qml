import QtQuick
import QtQuick.Layouts
ColumnLayout {
    id: page
    required property var hud
    spacing: 8
    property bool sure: false
    Head {
        Layout.fillWidth: true; text: "CLIPBOARD"; note: list.count + " ITEMS"
        Btn { implicitHeight: 24; text: page.sure ? "Clear all?" : "Clear"; on: page.sure; onClicked: { if (page.sure) { page.hud.clipModel.clearHistory(); page.sure = false } else { page.sure = true; reset.restart() } } }
    }
    Timer { id: reset; interval: 3000; onTriggered: page.sure = false }
    TextInput {
        id: find
        Layout.fillWidth: true
        color: "#f2f2f2"; font { family: hint.font.family; pixelSize: 13 }
        T { id: hint; visible: !find.text; text: "Type to filter..."; px: 13; dim: 0.4 }
    }
    ListView {
        id: list
        Layout.fillWidth: true; Layout.fillHeight: true
        clip: true; spacing: 0
        model: page.hud.clipModel
        delegate: Item {
            id: row
            required property int index
            required property var model
            readonly property string txt: String(model.display || "")
            readonly property bool pic: !txt && !!model.decoration
            readonly property bool match: !find.text || txt.toLowerCase().includes(find.text.toLowerCase())
            width: ListView.view.width; height: match ? 36 : 0; visible: match
            Rectangle {
                anchors { fill: parent; bottomMargin: 4 }
                radius: 3; color: Qt.rgba(0.95, 0.95, 0.95, m.containsMouse ? 0.16 : 0.06)
                T { x: 10; height: parent.height; text: String(row.index + 1).padStart(2, "0"); px: 10; dim: 0.45 }
                T { x: 38; width: parent.width - 76; height: parent.height; text: row.pic ? "[ image ]" : row.txt.slice(0, 300).replace(/\s+/g, " ").trim(); px: 12 }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: { page.hud.clipModel.moveToTop(row.model.uuid); page.hud.closeRequested() } }
                Btn { anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 4 } implicitWidth: 24; implicitHeight: 24; icon: "window-close-symbolic"; iconSize: 12; onClicked: page.hud.clipModel.remove(row.model.uuid) }
            }
        }
        T { anchors.centerIn: parent; visible: list.count === 0; text: "BUFFER_EMPTY"; dim: 0.4 }
    }
}
