import QtQuick
Item {
    id: pill
    required property var hud
    property int unread: 0
    property bool attached: false
    property bool covered: false     // the expanded notch is drawn on top of us
    readonly property bool hovered: m.containsMouse
    readonly property point origin: mapToItem(null, 0, 0)
    signal pressed()
    implicitWidth: c.implicitWidth + 28
    implicitHeight: 28
    function sceneRect() { const o = mapToItem(null, 0, 0); return Qt.rect(o.x, o.y, width, height) }
    Rectangle {
        visible: !pill.attached
        anchors.centerIn: parent
        width: parent.width; height: Math.min(parent.height - 4, 26); radius: height / 2
        color: Qt.rgba(0.95, 0.95, 0.95, pill.hud.open ? 0.2 : (m.containsMouse ? 0.14 : 0.07))
        border { width: 1; color: "#30f2f2f2" }
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    Notch {
        visible: pill.attached && !pill.covered
        x: -10; width: parent.width + 20; height: 32
        y: { pill.y; pill.height; pill.attached; return -pill.mapToItem(null, 0, 0).y } // reach the very top of the screen
        w: pill.width; h: 30
        fill: m.containsMouse ? Qt.lighter(pill.hud.ground, 1.8) : pill.hud.ground
    }
    PillContent { id: c; anchors.centerIn: parent; hud: pill.hud; unread: pill.unread; opacity: pill.covered ? 0 : 1 }
    MouseArea {
        id: m
        anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: e => { if (e.button === Qt.MiddleButton) { if (pill.hud.player) pill.hud.player.PlayPause() } else pill.pressed() }
        onWheel: e => pill.hud.setVolume(pill.hud.volume + (e.angleDelta.y > 0 ? 5 : -5))
    }
}
