import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5
PlasmoidItem {
    id: root
    Dye {}
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    readonly property var kind: ({ phone: { icon: "smartphone-symbolic", tip: "NEXUS phone" }, control: { icon: "configure-symbolic", tip: "Control station" }, carousel: { icon: "color-management-symbolic", tip: "All looks" } })[Plasmoid.configuration.opens] || ({ icon: "smartphone-symbolic", tip: "" })
    toolTipMainText: kind.tip
    function go(what) { sh.connectSource("\"$HOME/.config/hyper-aero/scripts/aero-shell\" " + what + " #" + Date.now()) }
    Plasmoid.onActivated: go(Plasmoid.configuration.opens)
    P5.DataSource { id: sh; engine: "executable"; onNewData: src => disconnectSource(src) }
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "NEXUS Phone"; icon.name: "smartphone"; onTriggered: root.go("phone") },
        PlasmaCore.Action { text: "Control Station"; icon.name: "configure"; onTriggered: root.go("control") },
        PlasmaCore.Action { text: "All Looks"; icon.name: "color-management"; onTriggered: root.go("carousel") },
        PlasmaCore.Action { text: "Edit Desktop Widgets"; icon.name: "document-edit"; onTriggered: root.go("edit") },
        PlasmaCore.Action { text: "Show or Hide Desktop Widgets"; icon.name: "view-visible"; onTriggered: root.go("widgets") },
        PlasmaCore.Action { text: "Switch Desktop Theme"; icon.name: "preferences-desktop-theme-global"; onTriggered: sh.connectSource("$HOME/.local/bin/rice next") }
    ]
    fullRepresentation: Item {
        Layout.minimumWidth: 30; Layout.preferredWidth: 30; Layout.maximumWidth: 30
        Rectangle {
            anchors.centerIn: parent; width: 24; height: 24; radius: 12
            gradient: Gloss { c: A.gel }
            border { width: 1; color: A.tone(A.white, 0.7) }
            scale: m.pressed ? 0.9 : m.containsMouse ? 1.1 : 1
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
            Rectangle { x: 4; y: 1.5; width: 16; height: 8; radius: 4; gradient: Gradient { GradientStop { position: 0; color: "#b0ffffff" } GradientStop { position: 1; color: "#08ffffff" } } }
            Kirigami.Icon { anchors.centerIn: parent; width: 14; height: 14; source: root.kind.icon; isMask: true; color: "#ffffff" }
        }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: e => root.go(e.button === Qt.MiddleButton ? "radial" : Plasmoid.configuration.opens) }
    }
}
