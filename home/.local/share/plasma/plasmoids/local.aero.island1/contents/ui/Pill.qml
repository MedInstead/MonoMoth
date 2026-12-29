import QtQuick
import QtQuick.Window
// The closed island. The glass behind it is the panel itself.
Item {
    id: pill
    required property var hud
    property int unread: 0
    property bool attached: false
    property bool covered: false
    readonly property bool hovered: m.containsMouse
    signal pressed()
    implicitWidth: c.implicitWidth + 12
    implicitHeight: 28
    function sceneRect() { const w = pill.Window.window ? Math.max(pill.width + 18, 60) : 150; return Qt.rect((Screen.width - w) / 2, 0, w, 36) }
    // "Attach to Top Edge": the pill's own panel is docked to the edge, or floats below it. A long panel that also holds other things is left alone.
    readonly property var bar: pill.Window.window
    function dock() { if (bar && bar.floating !== undefined && bar.lengthMode === 1 && bar.floating === attached) bar.floating = !attached }
    onBarChanged: Qt.callLater(dock)
    onAttachedChanged: Qt.callLater(dock)
    Rectangle { anchors { fill: parent; topMargin: 3; bottomMargin: 3 } radius: height / 2; color: A.sky; opacity: m.containsMouse && !pill.covered ? 0.22 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
    PillContent { id: c; anchors.centerIn: parent; hud: pill.hud; unread: pill.unread; lure: m.containsMouse ? m.mouseX - x : -1; opacity: pill.covered ? 0 : 1; still: pill.covered }
    MouseArea {
        id: m
        anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: e => { if (e.button === Qt.MiddleButton) { if (pill.hud.player) pill.hud.player.PlayPause() } else pill.pressed() }
        onWheel: e => pill.hud.setVolume(pill.hud.volume + (e.angleDelta.y > 0 ? 5 : -5))
    }
}
