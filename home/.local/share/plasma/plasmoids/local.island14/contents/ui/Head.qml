import QtQuick
import QtQuick.Layouts
RowLayout {
    property string text
    property string note: ""
    default property alias extra: slot.data
    spacing: 8
    T { text: "// " + parent.text; px: 11; strong: true; dim: 0.55; font.letterSpacing: 2 }
    Rectangle { Layout.fillWidth: true; height: 1; color: "#f2f2f2"; opacity: 0.15 }
    T { visible: text !== ""; text: parent.note; px: 11; dim: 0.55 }
    Row { id: slot; spacing: 6 }
}
