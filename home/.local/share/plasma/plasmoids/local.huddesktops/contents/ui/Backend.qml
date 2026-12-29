import QtQuick
import org.kde.taskmanager as TaskManager
import org.kde.plasma.workspace.dbus as DBus

// Reads desktops from the task manager library, changes them through KWin's D-Bus interface.
QtObject {
    id: root
    readonly property var ids: vdi.desktopIds
    readonly property var current: vdi.currentDesktop
    readonly property string iface: "org.kde.KWin.VirtualDesktopManager"
    property TaskManager.VirtualDesktopInfo vdi: TaskManager.VirtualDesktopInfo {}

    function call(iface, member, args) {
        const r = DBus.SessionBus.asyncCall({ service: "org.kde.KWin", path: "/VirtualDesktopManager", iface: iface, member: member, arguments: args });
        r.finished.connect(() => { if (r.isError) console.warn("HUD desktops:", member, r.error.message); r.destroy() });
    }
    function activate(id) { call("org.freedesktop.DBus.Properties", "Set", [new DBus.string(iface), new DBus.string("current"), new DBus.variant(String(id))]) }
    function step(d) { const n = ids.length, i = ids.indexOf(current); if (n > 1) activate(ids[(i + d + n) % n]) }
    function add() { if (ids.length < 20) call(iface, "createDesktop", [new DBus.uint32(ids.length), new DBus.string("Desktop " + (ids.length + 1))]) }
    function removeLast() { if (ids.length > 1) call(iface, "removeDesktop", [new DBus.string(String(ids[ids.length - 1]))]) }
}
