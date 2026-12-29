import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import org.kde.taskmanager as TaskManager
// Some apps (Discord and others built on Electron) ask to be shown when their icon is clicked, but cannot take the
// activation pass Wayland wants for it, so the request is refused. The desktop may do it, so we do it for them.
Item {
    id: r
    visible: false
    property var job: null
    readonly property var role: TaskManager.AbstractTasksModel
    TaskManager.TasksModel { id: tasks; groupMode: TaskManager.TasksModel.GroupDisabled; filterByVirtualDesktop: false; filterByActivity: false; filterByScreen: false }
    function get(i, what) { return tasks.data(tasks.makeModelIndex(i), what) }

    // which process owns a tray icon; the bus knows
    property var pids: ({})
    function learn(source) {
        const name = String(source ?? "").split("/")[0];
        if (!name || pids[name]) return;
        const reply = DBus.SessionBus.asyncCall({ service: "org.freedesktop.DBus", path: "/org/freedesktop/DBus", iface: "org.freedesktop.DBus", member: "GetConnectionUnixProcessID", arguments: [new DBus.string(name)], signature: "(s)" });
        reply.finished.connect(() => { if (!reply.isError) pids[name] = Number(reply.value) });
    }

    // the windows of the app behind a tray icon: by process number, or by name when that is not known
    function windows(source, names) {
        const pid = pids[String(source).split("/")[0]] ?? 0;
        const plain = s => String(s ?? "").toLowerCase().replace(/\.desktop$/, "");
        const want = names.map(plain).filter(s => s.length > 2);
        const byPid = [], byName = [];
        for (let i = 0; i < tasks.count; i++) {
            if (!get(i, role.IsWindow)) continue;
            const w = { row: i, active: get(i, role.IsActive) === true, min: get(i, role.IsMinimized) === true, asks: get(i, role.IsDemandingAttention) === true };
            if (pid > 0 && get(i, role.AppPid) === pid) byPid.push(w);
            else if (want.includes(plain(get(i, role.AppId))) || want.includes(plain(get(i, role.AppName)))) byName.push(w);
        }
        return byPid.length > 0 ? byPid : byName;
    }
    function before(source, names) {
        const w = windows(source, names);
        // was it in front already, or not minimized? then a window that ends up minimized was put there by the app itself
        job = { source: source, names: names, active: w.some(x => x.active), min: w.length > 0 && w.every(x => x.min) };
    }
    function after() { if (job) wait.restart() }
    Timer {
        id: wait
        interval: 350
        onTriggered: {
            const j = r.job; r.job = null;
            if (!j || j.active) return;
            const w = r.windows(j.source, j.names);
            if (w.length === 0 || w.some(x => x.active)) return;
            const pick = w.find(x => x.asks && (!x.min || j.min)) ?? (j.min ? w.find(x => x.min) : undefined);
            if (pick) tasks.requestActivate(tasks.makeModelIndex(pick.row));
        }
    }
}
