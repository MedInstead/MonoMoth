import QtQuick
import org.kde.kirigami as Kirigami
Rectangle {
    id: t
    property string icon
    property string title
    property string sub: ""
    property bool on: false
    property bool busy: false
    signal clicked()
    implicitHeight: 44
    radius: 3
    color: Qt.rgba(0.95, 0.95, 0.95, on ? 0.88 : (m.containsMouse ? 0.15 : 0.06))
    opacity: busy ? 0.5 : 1
    Behavior on color { ColorAnimation { duration: 140 } }
    readonly property color ink: on ? "#141416" : "#f2f2f2"
    Kirigami.Icon { id: i; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } width: 18; height: 18; source: t.icon; isMask: true; color: t.ink }
    Column {
        anchors { left: i.right; leftMargin: 9; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        T { width: parent.width; text: t.title; px: 11; strong: true; color: t.ink }
        T { width: parent.width; text: t.busy ? "..." : t.sub; px: 10; dim: 0.65; color: t.ink }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; enabled: !t.busy; onClicked: t.clicked() }
}
