import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    Dye {}
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "Add Desktop"; icon.name: "list-add"; onTriggered: desk.add() },
        PlasmaCore.Action { text: "Remove Last Desktop"; icon.name: "list-remove"; enabled: desk.ids.length > 1; onTriggered: desk.removeLast() }
    ]
    Backend { id: desk }
    fullRepresentation: Switcher {
        backend: desk
        edge: Plasmoid.location === PlasmaCore.Types.TopEdge ? "top" : (Plasmoid.location === PlasmaCore.Types.BottomEdge ? "bottom" : "")
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.maximumWidth: implicitWidth
    }
}
