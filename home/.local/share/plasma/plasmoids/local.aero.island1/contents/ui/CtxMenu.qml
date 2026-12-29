import QtQuick
// Right-click menu drawn inside the panel, so it never takes focus away from it.
Item {
    id: menu
    required property var hud
    property bool shown: false
    anchors.fill: parent
    visible: shown
    z: 100
    function popup(x, y) { box.x = Math.max(4, Math.min(x, width - box.width - 4)); box.y = Math.max(4, Math.min(y, height - box.height - 4)); shown = true }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onPressed: menu.shown = false; onWheel: {} }
    Rectangle {
        id: box
        objectName: "menuBox"
        width: 300; height: col.height + 12
        radius: 14; color: A.mix(A.bg, A.white, A.night ? 0.05 : 0.6); border { width: 1; color: A.wash(0.27) }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons } // clicks between items keep the menu open
        Column {
            id: col
            y: 6; width: parent.width
            Repeater {
                model: [["Attach to top edge", "attached", menu.hud.attached], ["Open on hover", "hoverOpen", menu.hud.hoverOpen], ["Blur background", "blur", menu.hud.blur], ["Show notifications here", "toasts", menu.hud.toasts]]
                Rectangle {
                    required property var modelData
                    objectName: "menu-" + modelData[1]
                    width: col.width; height: 30
                    color: ma.containsMouse ? A.wash(0.16) : "transparent"
                    Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; visible: parent.modelData[2] !== null; width: 12; height: 12; radius: 2; color: "transparent"; border { width: 1; color: A.ink }
                        Rectangle { anchors { fill: parent; margins: 3 } color: A.ink; visible: parent.parent.modelData[2] === true } }
                    T { x: 34; height: parent.height; text: parent.modelData[0]; px: 12 }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { menu.shown = false; menu.hud.optionToggled(parent.modelData[1]) } }
                }
            }
            Repeater {
                model: [["Open delay", "openDelay", 1000, 50, "ms"], ["Close delay", "closeDelay", 2000, 50, "ms"], ["Transparency", "transparency", 90, 5, "%"]]
                Item {
                    id: sl
                    required property var modelData
                    readonly property bool usable: modelData[1] === "transparency" || menu.hud.hoverOpen
                    width: col.width; height: 46
                    opacity: usable ? 1 : 0.35
                    T { x: 12; y: 4; text: sl.modelData[0]; px: 11; dim: 0.75 }
                    T { anchors { right: parent.right; rightMargin: 12 } y: 4; text: Math.round(menu.hud[sl.modelData[1]]) + " " + sl.modelData[4]; px: 11; strong: true }
                    Ticks {
                        objectName: "slider-" + sl.modelData[1]
                        x: 12; y: 22; width: parent.width - 24; height: 18
                        interactive: sl.usable
                        max: sl.modelData[2]; count: 40; wheelStep: sl.modelData[3]
                        value: menu.hud[sl.modelData[1]]
                        onMoved: v => menu.hud.optionSet(sl.modelData[1], Math.round(v / sl.modelData[3]) * sl.modelData[3])
                    }
                }
            }
            Rectangle {
                objectName: "menu-close"
                width: col.width; height: 30; color: cl.containsMouse ? A.wash(0.16) : "transparent"
                T { x: 34; height: parent.height; text: "Close"; px: 12 }
                MouseArea { id: cl; anchors.fill: parent; hoverEnabled: true; onClicked: { menu.shown = false; menu.hud.closeRequested() } }
            }
        }
    }
}
