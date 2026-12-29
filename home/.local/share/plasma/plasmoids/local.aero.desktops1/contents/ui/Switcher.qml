import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.plasma.plasma5support as P5

Item {
    id: root
    required property var backend
    property string edge: ""
    readonly property color ink: A.ink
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

    Row {
        id: row
        anchors.centerIn: parent
        height: parent.height
        spacing: 3
        Repeater {
            id: cells
            model: root.backend.ids
            Item {
                id: cell
                required property int index
                required property var modelData
                readonly property bool current: modelData === root.backend.current
                width: current ? 40 : 30
                height: row.height
                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                TaskManager.TasksModel { id: tasks; filterByVirtualDesktop: true; virtualDesktop: cell.modelData; groupMode: TaskManager.TasksModel.GroupDisabled }
                Rectangle {
                    anchors { fill: parent; topMargin: 3; bottomMargin: 3 }
                    radius: height / 2
                    gradient: Gloss { c: A.gel }
                    border { width: 1; color: A.tone(A.white, 0.5) }
                    opacity: cell.current ? 1 : mouse.containsMouse ? 0.35 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                }
                T { anchors.centerIn: parent; text: String(cell.index + 1).padStart(2, "0"); px: 11; strong: true; font.family: A.mono; color: cell.current ? A.lit : A.ink; dim: cell.current ? 1 : (mouse.containsMouse ? 0.95 : (tasks.count > 0 ? 0.75 : 0.35)) }
                MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.backend.activate(cell.modelData) }
            }
        }
        Item {
            id: plus
            width: 26
            height: row.height
            T { anchors.centerIn: parent; text: "+"; px: 14; strong: true; dim: plusMouse.containsMouse ? 1 : 0.4 }
            MouseArea { id: plusMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.backend.add() }
        }
    }
}
