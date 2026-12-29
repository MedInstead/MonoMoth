import QtQuick
import org.kde.kirigami as Kirigami
Rectangle {
    id: b
    property string icon: ""
    property string text: ""
    property bool on: false
    property bool tint: true
    property int iconSize: 18
    signal clicked()
    implicitWidth: r.implicitWidth + 16
    implicitHeight: 30
    radius: 3
    color: Qt.rgba(0.95, 0.95, 0.95, on ? 0.9 : (m.pressed ? 0.28 : (m.containsMouse ? 0.16 : 0.07)))
    opacity: enabled ? 1 : 0.35
    Behavior on color { ColorAnimation { duration: 120 } }
    Row {
        id: r
        anchors.centerIn: parent
        spacing: 6
        Kirigami.Icon { visible: b.icon !== ""; anchors.verticalCenter: parent.verticalCenter; width: b.iconSize; height: b.iconSize; source: b.icon; isMask: b.tint; color: b.on ? "#141416" : "#f2f2f2" }
        T { visible: b.text !== ""; anchors.verticalCenter: parent.verticalCenter; text: b.text; px: 11; color: b.on ? "#141416" : "#f2f2f2" }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
}
