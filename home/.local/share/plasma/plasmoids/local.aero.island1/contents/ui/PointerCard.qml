import QtQuick
// One of the mouse pointers to pick from; the one in use is lit.
Rectangle {
    id: card
    property url pic
    property string name
    property bool on: false
    signal clicked()
    implicitHeight: 48
    radius: 14
    gradient: Gloss { c: card.on ? A.gel : A.button }
    border { width: 1; color: m.containsMouse ? A.sky : A.tone(A.night ? A.accent : A.sel, 0.4) }
    Row {
        anchors.centerIn: parent
        spacing: 10
        Image { anchors.verticalCenter: parent.verticalCenter; width: 32; height: 32; source: card.pic; sourceSize: Qt.size(96, 96); mipmap: true }
        T { anchors.verticalCenter: parent.verticalCenter; text: card.name; px: 12; strong: true; color: card.on ? A.lit : A.ink }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: card.clicked() }
}
