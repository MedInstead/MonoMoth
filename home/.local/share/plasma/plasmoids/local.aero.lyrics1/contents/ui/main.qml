import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
PlasmoidItem {
    Dye {}
    id: root
    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal || Plasmoid.formFactor === PlasmaCore.Types.Vertical
    preferredRepresentation: inPanel ? compactRepresentation : fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: src.track || "HUD Lyrics"
    toolTipSubText: src.artist
    Loader { id: gaming; source: "Gaming.qml"; readonly property bool on: item ? item.on : false } // game mode and Power Saver: no lyrics
    Source { id: src; web: Plasmoid.configuration.web; wanted: !gaming.on }
    function pick(auto_, one) { Plasmoid.configuration.autoLayout = auto_; Plasmoid.configuration.oneLine = one }
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "Layout: Automatic"; checkable: true; checked: Plasmoid.configuration.autoLayout; onTriggered: root.pick(true, Plasmoid.configuration.oneLine) },
        PlasmaCore.Action { text: "Layout: One Line"; checkable: true; checked: !Plasmoid.configuration.autoLayout && Plasmoid.configuration.oneLine; onTriggered: root.pick(false, true) },
        PlasmaCore.Action { text: "Layout: Several Lines"; checkable: true; checked: !Plasmoid.configuration.autoLayout && !Plasmoid.configuration.oneLine; onTriggered: root.pick(false, false) }
    ]
    fullRepresentation: Layouts {
        visible: !gaming.on
        Layout.minimumWidth: 200; Layout.minimumHeight: 32 // the same in every layout, so switching never resizes the widget
        Layout.preferredWidth: root.inPanel ? 420 : 900; Layout.preferredHeight: root.inPanel ? 460 : 160
        src: root.source
        autoLayout: Plasmoid.configuration.autoLayout && !root.inPanel
        oneLine: Plasmoid.configuration.oneLine && !root.inPanel
        oneSize: Plasmoid.configuration.oneSize; oneBackground: Plasmoid.configuration.background
        multiSize: root.inPanel ? 15 : Plasmoid.configuration.multiSize; multiBackground: root.inPanel ? 0 : Plasmoid.configuration.multiBackground
    }
    readonly property var source: src
    // in a panel: the line being sung; click for all of them
    compactRepresentation: Item {
        Layout.minimumWidth: t.width + 16; Layout.preferredWidth: t.width + 16
        T { id: t; anchors.centerIn: parent; width: Math.min(implicitWidth, 360); px: 12; text: gaming.on ? "// LYRICS" : root.source.synced && root.source.line >= 0 ? root.source.lines[root.source.line].text || "· · ·" : root.source.track || "// LYRICS" }
        MouseArea { anchors.fill: parent; onClicked: root.expanded = !root.expanded }
    }
}
