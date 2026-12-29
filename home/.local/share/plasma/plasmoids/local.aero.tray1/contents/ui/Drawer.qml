import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
// The extra icons
PlasmaCore.AppletPopup {
    id: d
    required property var owner
    readonly property int columns: Math.max(3, Math.min(5, Math.ceil(Math.sqrt(owner.extras.count))))
    readonly property int size: 46
    property alias dropActive: drop.containsDrag
    popupDirection: Plasmoid.location === PlasmaCore.Types.TopEdge ? Qt.BottomEdge : Qt.TopEdge
    margin: 6
    hideOnWindowDeactivate: owner.dragged === ""
    appletInterface: owner.host
    removeBorderStrategy: PlasmaCore.AppletPopup.Never
    onVisibleChanged: if (visible) { requestActivate(); body.entered = false; Qt.callLater(() => body.entered = true) } else body.entered = false
    mainItem: Item {
        id: body
        property bool entered: false
        readonly property int rows: Math.max(1, Math.ceil(d.owner.extras.count / d.columns))
        implicitWidth: d.columns * d.size + 20; implicitHeight: rows * d.size + 20
        width: implicitWidth; height: implicitHeight
        Keys.onEscapePressed: d.visible = false
        Rectangle { anchors.fill: parent; radius: 10; color: A.tone(A.sky, 0.14); border { width: 1.5; color: A.sky } opacity: drop.containsDrag ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
        Text { anchors.centerIn: parent; visible: d.owner.extras.count === 0; text: "Drop icons here"; color: A.ink; opacity: 0.5; font { family: A.face; pixelSize: 12 } }
        Repeater {
            model: d.owner.extras
            Cell {
                id: cell
                required property int index
                required property string itemKey
                key: itemKey
                owner: d.owner; onBar: false; place: d.owner.button
                entry: d.owner.entries[itemKey] ?? null
                width: d.size; height: d.size
                x: 10 + (index % d.columns) * d.size
                y: 10 + Math.floor(index / d.columns) * d.size + (1 - come) * 14
                opacity: come
                property real come: 0
                Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                SequentialAnimation { // they float up one after another
                    running: body.entered
                    onRunningChanged: if (!running && !body.entered) cell.come = 0
                    PropertyAction { target: cell; property: "come"; value: 0 }
                    PauseAnimation { duration: 28 * Math.max(0, cell.index) }
                    NumberAnimation { target: cell; property: "come"; to: 1; duration: 260; easing.type: Easing.OutCubic }
                }
                later: true
                onUsed: d.owner.openLater(itemKey)
            }
        }
        DropArea {
            id: drop
            anchors.fill: parent
            keys: ["application/x-moth-tray"]
            onDropped: event => { d.owner.wish = { to: "drawer" }; event.accept(Qt.MoveAction) }
        }
    }
}
