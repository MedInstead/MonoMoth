import QtQuick
import org.kde.plasma.workspace.dbus as DBus
// "on" while the rice's game mode is on (rice-game.service is running). Loaded through a Loader, so the widget works without it.
DBus.Properties {
    id: unit
    property bool on: false
    function look() { const s = properties.ActiveState; on = String(s && s.value !== undefined ? s.value : s) === "active" }
    busType: DBus.BusType.Session
    service: "org.freedesktop.systemd1"; path: "/org/freedesktop/systemd1/unit/rice_2dgame_2eservice"; iface: "org.freedesktop.systemd1.Unit"
    onRefreshed: look()
    onPropertiesChanged: look()
}
