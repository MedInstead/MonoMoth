import QtQuick
// The mouse pointer in use. A click takes the next one, the wheel goes both ways; the drops show how many there are.
Rectangle {
    id: card
    property url pic
    property string name
    property int at: 0
    property int count: 0
    property bool known: true
    signal step(int by)
    implicitHeight: 48
    radius: 14
    gradient: Gloss { c: A.button }
    border { width: 1; color: m.containsMouse ? A.sky : A.tone(A.night ? A.accent : A.sel, 0.4) }
    scale: m.pressed ? 0.98 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    onNameChanged: arrive.restart()
    ParallelAnimation {
        id: arrive
        NumberAnimation { target: show; property: "opacity"; from: 0; to: 1; duration: 220 }
        NumberAnimation { target: slide; property: "x"; from: 14; to: 0; duration: 260; easing.type: Easing.OutCubic }
    }
    Row {
        id: show
        x: 14; anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        transform: Translate { id: slide }
        Image { anchors.verticalCenter: parent.verticalCenter; width: 32; height: 32; source: card.pic; fillMode: Image.PreserveAspectFit; mipmap: true }
        T { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, card.width - 110 - marks.width); elide: Text.ElideRight; text: card.name; px: 13; strong: true }
    }
    Row {
        id: marks
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 5
        Repeater { model: card.count > 1 && card.count <= 12 ? card.count : 0; Rectangle { required property int index; readonly property bool now: card.known && index === card.at; anchors.verticalCenter: parent.verticalCenter; width: now ? 9 : 6; height: width; radius: width / 2; color: now ? A.sky : A.wash(0.28); Behavior on width { NumberAnimation { duration: 160 } } } }
        T { visible: card.count > 12; text: (card.at + 1) + " / " + card.count; px: 11; dim: 0.7 }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: card.step(1); onWheel: w => { if (w.angleDelta.y) card.step(w.angleDelta.y > 0 ? -1 : 1) } }
}
