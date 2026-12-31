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
        Loader { source: "Previews.qml" } // smaller window previews for the taskbar; on its own, so an error there never touches the tray
        Loader { source: "Launcher.qml" } // the moth on the application launcher flaps when clicked; on its own for the same reason
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.maximumWidth: implicitWidth
    }
}
