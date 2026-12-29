import QtQuick
// A gel bar with a glass knob; same use as the tick bar of the HUD widgets.
Item {
    id: k
    property real value: 0
    property real max: 1
    property real mark: max
    property int count: 40
    property bool interactive: true
    property real wheelStep: max / 20
    property real dragValue: -1
    readonly property real shown: dragValue >= 0 ? dragValue : value
    readonly property real part: Math.max(0, Math.min(1, shown / Math.max(0.0001, max)))
    signal moved(real v)
    signal released(real v)
    implicitHeight: 16
    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 8; radius: 4; color: A.night ? "#66000000" : A.wash(0.16); border { width: 1; color: A.wash(0.14) }
        Rectangle { // past the mark (over 100% volume) in the warning color
            width: Math.max(k.part > 0 ? 8 : 0, parent.width * k.part); height: parent.height; radius: 4
            gradient: Gloss { c: A.gel }
            Rectangle { visible: k.mark < k.max && k.shown > k.mark; x: track.width * k.mark / k.max; width: Math.max(0, parent.width - x); height: parent.height; radius: 4; color: A.bad }
        }
        Rectangle { visible: k.mark < k.max; x: parent.width * k.mark / k.max; y: -3; width: 1; height: 14; color: A.wash(0.4) }
    }
    Rectangle {
        visible: k.interactive && k.enabled
        width: 16; height: 16; radius: 8; anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(k.width - width, k.width * k.part - width / 2))
        gradient: Gloss { c: [A.white, A.mix(A.white, A.sky, 0.15), A.mix(A.white, A.sky, 0.45), A.mix(A.white, A.sky, 0.2)] }
        border { width: 1; color: A.tone(A.sel, 0.8) }
        scale: ma.pressed ? 1.15 : ma.containsMouse ? 1.08 : 0.9
        Behavior on scale { NumberAnimation { duration: 120 } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: k.interactive; hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        function at(x) { return Math.max(0, Math.min(1, x / width)) * k.max }
        onPressed: e => { k.dragValue = at(e.x); k.moved(k.dragValue) }
        onPositionChanged: e => { if (pressed) { k.dragValue = at(e.x); k.moved(k.dragValue) } }
        onReleased: { k.released(k.dragValue); hold.restart() }
        onCanceled: k.dragValue = -1
        onWheel: e => { const v = Math.max(0, Math.min(k.max, k.value + (e.angleDelta.y > 0 ? 1 : -1) * k.wheelStep)); k.moved(v); k.released(v) }
    }
    Timer { id: hold; interval: 500; onTriggered: k.dragValue = -1 }
}
