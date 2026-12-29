import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    Dye {}
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.contextualActions: [ PlasmaCore.Action { text: "Reset Pinned Icons"; icon.name: "edit-undo"; onTriggered: Plasmoid.configuration.pinned = Plasmoid.configuration.pinnedDefault } ]
    fullRepresentation: Strip {
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.maximumWidth: implicitWidth
    }
}
