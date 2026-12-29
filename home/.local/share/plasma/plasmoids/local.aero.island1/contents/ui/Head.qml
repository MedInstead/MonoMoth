import QtQuick
import QtQuick.Layouts
RowLayout {
    property string text
    property string note: ""
    default property alias extra: slot.data
    spacing: 8
    T { text: parent.text; px: 10; font.family: A.title; font.weight: Font.Normal }
    Row { Layout.fillWidth: true; Layout.preferredWidth: 10; clip: true; spacing: 3; Repeater { model: Math.max(0, Math.floor(parent.width / 7)); Rectangle { width: 4; height: 1; color: A.wash(0.28) } } }
    T { visible: text !== ""; text: parent.note; px: 10; dim: 0.6 }
    Row { id: slot; spacing: 6 }
}
