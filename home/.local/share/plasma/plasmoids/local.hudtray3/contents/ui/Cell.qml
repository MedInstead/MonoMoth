import QtQuick
import org.kde.plasma.core as PlasmaCore
// An icon you can click, scroll on, and pick up
PlasmaCore.ToolTipArea {
    id: c
    property var entry: null
    property var owner
    property bool onBar: true
    property Item place: c                  // where popups open
    property string key: ""
    readonly property bool lifted: owner.dragged === key
    readonly property var face: entry ? entry.face : ({})
    property bool later: false              // left clicks are handled by used() alone
    signal used()
    width: 32; height: 32
    mainText: entry ? entry.title : ""
    subText: entry ? entry.sub : ""
    textFormat: Text.AutoText
    active: owner.dragged === ""

    Rectangle {
        id: tile
        anchors.centerIn: parent
        width: Math.min(c.width, c.height) - 2; height: width; radius: 5
        color: "#f2f2f2"
        opacity: c.lifted ? 0 : m.pressed ? 0.2 : m.containsMouse || (c.entry && c.entry.open) ? 0.12 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }
    Glyph {
        id: pic
        anchors.centerIn: parent
        anchors.verticalCenterOffset: m.containsMouse && !m.pressed && !c.lifted ? -1 : 0
        scale: m.pressed ? 0.88 : m.containsMouse ? 1.08 : 1
        opacity: c.lifted ? 0.15 : (c.face.lit ?? true) || m.containsMouse ? 1 : 0.42
        kind: c.face.kind ?? ""
        level: c.face.level ?? 0
        on: c.face.on ?? true
        extra: c.face.extra ?? false
        ink: c.face.ink ?? "#f2f2f2"
        fallback: c.face.fallback ?? null
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 120 } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }
    Rectangle { // its popup is open
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -1 }
        width: c.entry && c.entry.open ? 14 : 0; height: 2; radius: 1; color: "#f2f2f2"
        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
    Rectangle { // wants attention
        visible: c.entry !== null && c.entry !== undefined && c.entry.alert
        x: parent.width - 10; y: 4; width: 5; height: 5; radius: 2.5; color: "#ff4a4a"
        SequentialAnimation on opacity { running: visible; loops: Animation.Infinite; NumberAnimation { to: 0.25; duration: 700 } NumberAnimation { to: 1; duration: 700 } }
    }
    MouseArea {
        id: m
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        drag.target: pressedButtons === Qt.LeftButton ? hand : null
        drag.threshold: 6
        onPressed: mouse => {
            c.hideImmediately();
            hand.x = 0; hand.y = 0; hand.Drag.hotSpot = Qt.point(20, 20);
            if (mouse.button === Qt.LeftButton) shadow.grabToImage(r => hand.Drag.imageSource = r.url);
            if (c.entry && !(c.later && mouse.button === Qt.LeftButton)) c.entry.press(mouse, c.place);
        }
        onClicked: mouse => {
            if (c.later && mouse.button === Qt.LeftButton) c.used();
            else if (c.entry) c.entry.click(mouse, c.place);
        }
        onWheel: wheel => { if (c.entry) c.entry.roll(wheel) }
    }
    Item { // what follows the pointer: a real system drag, because bar and drawer are two windows
        id: hand
        width: 1; height: 1
        Drag.active: m.drag.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.MoveAction
        Drag.mimeData: ({ "application/x-moth-tray": c.key })
        Drag.onDragStarted: c.owner.lift(c.key)
        Drag.onDragFinished: c.owner.letGo()
    }
    Item { // the picture for it, drawn behind everything
        id: shadow
        width: 40; height: 40; z: -10; opacity: 0
        Rectangle { anchors.fill: parent; radius: 7; color: "#d0101013"; border { width: 1; color: "#80f2f2f2" } }
        Glyph { anchors.centerIn: parent; kind: pic.kind; level: pic.level; on: pic.on; extra: pic.extra; ink: pic.ink; fallback: pic.fallback }
    }
}
