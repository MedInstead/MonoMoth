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
    radius: 14
    border { width: 1; color: m.containsMouse ? A.sky : A.tone(A.night ? A.accent : A.sel, 0.4) }
    gradient: Gloss { c: t.on ? A.gel : A.button }
    opacity: busy ? 0.55 : 1
    Rectangle { anchors { fill: parent; margins: 1 } radius: 13; color: A.sky; opacity: m.containsMouse ? 0.16 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
    readonly property color ink: on ? A.lit : A.ink
    Kirigami.Icon { id: i; anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter } width: 18; height: 18; source: t.icon; isMask: true; color: t.on ? A.lit : (A.night ? A.accent : A.sel) }
    Column {
        anchors { left: i.right; leftMargin: 9; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        T { width: parent.width; text: t.title; px: 11; strong: true; color: t.ink }
        T { width: parent.width; text: t.busy ? "..." : t.sub; px: 10; dim: 0.75; color: t.ink }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; enabled: !t.busy; onClicked: t.clicked() }
}
