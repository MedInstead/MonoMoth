import QtQuick
// Tick bar in the style of the volume display. value and max share one unit; "moved" fires while dragging or scrolling.
Item {
    id: k
    property real value: 0
    property real max: 1
    property real mark: max          // ticks past this are taller
    property int count: 40
    property bool interactive: true
    property real wheelStep: max / 20
    property real dragValue: -1
    readonly property real shown: dragValue >= 0 ? dragValue : value
    signal moved(real v)
    signal released(real v)
    implicitHeight: 16
    Row {
        anchors.fill: parent
        Repeater {
            model: k.count
            Item {
                required property int index
                readonly property real at: (index + 1) * k.max / k.count
                width: k.width / k.count
                height: k.height
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(2, Math.round(parent.width * 0.4))
                    height: parent.at > k.mark * 1.001 ? k.height : k.height * 0.62
                    color: "#f2f2f2"
                    opacity: k.shown > 0 && k.shown >= parent.at - k.max / k.count / 2 ? 1 : 0.18
                }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: k.interactive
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
