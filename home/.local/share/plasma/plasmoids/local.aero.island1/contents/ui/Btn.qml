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
    implicitWidth: r.implicitWidth + 18
    implicitHeight: 30
    radius: Math.min(height / 2, 14)
    border { width: 1; color: m.containsMouse ? A.sky : A.tone(A.night ? A.accent : A.sel, 0.45) }
    gradient: Gloss { c: b.on || m.pressed ? A.gel : A.button }
    opacity: enabled ? 1 : 0.4
    scale: m.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Rectangle { anchors { fill: parent; margins: 1 } radius: parent.radius - 1; color: A.sky; opacity: m.containsMouse && !m.pressed ? 0.18 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
    readonly property color ink: on || m.pressed ? A.lit : (A.night ? A.ink : A.accent)
    Row {
        id: r
        anchors.centerIn: parent
        spacing: 6
        Kirigami.Icon { visible: b.icon !== ""; anchors.verticalCenter: parent.verticalCenter; width: b.iconSize; height: b.iconSize; source: b.icon; isMask: b.tint; color: b.ink }
        T { visible: b.text !== ""; anchors.verticalCenter: parent.verticalCenter; text: b.text; px: 11; strong: true; color: b.ink }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
}
