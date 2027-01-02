import QtQuick
import org.kde.plasma.workspace.dbus as DBus
// "on" while the widgets should hold still: in the rice's game mode (rice-game.service is running) and in KDE's Power Saver mode.
// Loaded through a Loader, so the widget works without it.
Item {
    id: still
    visible: false
    property bool game: false
    property bool saver: false
    readonly property bool on: game || saver
    function text(v) { return String(v && v.value !== undefined ? v.value : v) }
    DBus.Properties {
        id: unit
        function look() { still.game = still.text(properties.ActiveState) === "active" }
        busType: DBus.BusType.Session
        service: "org.freedesktop.systemd1"; path: "/org/freedesktop/systemd1/unit/rice_2dgame_2eservice"; iface: "org.freedesktop.systemd1.Unit"
        onRefreshed: look()
        onPropertiesChanged: look()
    }
    DBus.Properties {
        id: power
        function look() { still.saver = still.text(properties.ActiveProfile) === "power-saver" }
        busType: DBus.BusType.System
        service: "org.freedesktop.UPower.PowerProfiles"; path: "/org/freedesktop/UPower/PowerProfiles"; iface: "org.freedesktop.UPower.PowerProfiles"
        onRefreshed: look()
        onPropertiesChanged: look()
    }
}
