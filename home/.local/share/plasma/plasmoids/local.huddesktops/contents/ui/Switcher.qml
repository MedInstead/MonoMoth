import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.plasma.plasma5support as P5

Item {
    id: root
    required property var backend
    property string edge: ""
    readonly property color ink: "#f2f2f2"
    implicitWidth: row.implicitWidth + 12
    implicitHeight: 28

    function roman(n) {
        let r = "";
        for (const [v, s] of [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]) while (n >= v) { r += s; n -= v }
        return r;
    }

    // Tell the KWin drop script where each numeral is (relative to the panel).
    property string lastZones: ""
    function publish() {
        if (!edge || !visible) return;
        const z = [];
        for (let i = 0; i < cells.count; i++) { const c = cells.itemAt(i); if (!c) return; z.push(Math.round(c.mapToItem(null, 0, 0).x) + "," + Math.round(c.width)) }
        z.push(Math.round(plus.mapToItem(null, 0, 0).x) + "," + Math.round(plus.width));
        const s = edge + ";" + z.join(";");
        if (s === lastZones) return;
        lastZones = s;
        sh.connectSource("kwriteconfig6 --file kwinrc --group Script-hud-desktop-drop --key zones '" + s + "' && qdbus6 org.kde.KWin /KWin reconfigure");
    }
    P5.DataSource { id: sh; engine: "executable"; onNewData: source => disconnectSource(source) }
    Timer { interval: 1500; repeat: true; running: root.edge !== ""; onTriggered: root.publish() }

    WheelHandler {
        property real acc: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            acc += event.angleDelta.y || event.angleDelta.x;
            while (acc >= 120) { acc -= 120; root.backend.step(-1) }
            while (acc <= -120) { acc += 120; root.backend.step(1) }
        }
    }

    component Glyph: Text {
        anchors.centerIn: parent
        color: root.ink
        font { family: Kirigami.Theme.defaultFont.family; pixelSize: 13; letterSpacing: 1 }
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        height: parent.height
        Repeater {
            id: cells
            model: root.backend.ids
            Item {
                id: cell
                required property int index
                required property var modelData
                readonly property bool current: modelData === root.backend.current
                width: Math.max(26, label.implicitWidth + 14)
                height: row.height
                TaskManager.TasksModel { id: tasks; filterByVirtualDesktop: true; virtualDesktop: cell.modelData; groupMode: TaskManager.TasksModel.GroupDisabled }
                Glyph {
                    id: label
                    text: root.roman(cell.index + 1)
                    opacity: cell.current ? 1 : (mouse.containsMouse ? 0.85 : (tasks.count > 0 ? 0.6 : 0.3))
                    font.weight: cell.current ? Font.Bold : Font.Normal
                }
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
                    height: 2
                    width: cell.current ? cell.width - 10 : 0
                    color: root.ink
                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }
                MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.backend.activate(cell.modelData) }
            }
        }
        Item {
            id: plus
            width: 26
            height: row.height
            Glyph { text: "+"; opacity: plusMouse.containsMouse ? 1 : 0.3 }
            MouseArea { id: plusMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.backend.add() }
        }
    }
}
