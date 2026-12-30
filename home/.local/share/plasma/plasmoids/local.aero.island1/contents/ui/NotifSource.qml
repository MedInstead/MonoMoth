import QtQuick
import org.kde.notificationmanager as NM
import org.kde.taskmanager as TaskManager
import plasma.applet.org.kde.plasma.notifications as Stock
// Uses the popup list of Plasma's own notification applet and switches off only its popup windows.
// Rules (Do Not Disturb, per-app settings), history and sounds stay with Plasma.
QtObject {
    id: src
    readonly property var g: Stock.Globals
    readonly property var model: g.popupNotificationsModel
    readonly property int popupTimeout: g.notificationSettings.popupTimeout
    readonly property bool permanentJobs: g.notificationSettings.permanentJobPopups
    Component.onCompleted: g.popupInstantiator.active = false
    property bool ending: false
    Component.onDestruction: { ending = true; g.popupInstantiator.active = true }
    // another copy of the island being removed switches them on again: keep them off while this one is in charge
    property Connections guard: Connections { target: src.g.popupInstantiator; function onActiveChanged() { if (!src.ending && src.g.popupInstantiator.active) src.g.popupInstantiator.active = false } }
    function put(i, role) { model.setData(idx(i), true, role) } // the card's own "model" is read-only: writing there fails and the card comes back forever
    function idx(i) { return model.index(i, 0) }
    function mode(m) { return m.resident ? NM.Notifications.None : NM.Notifications.Close }
    function shown(i, m) {
        model.stopTimeout(idx(i));
        model.playSoundHint(idx(i));
        if (m.type === NM.Notifications.NotificationType && m.desktopEntry && !m.notifyRcName) { g.notificationSettings.registerKnownApplication(m.desktopEntry); g.notificationSettings.save() }
    }
    function gone(id) { model.startTimeout(id) }
    function expire(i, m) {
        const some = m.hasDefaultAction || (m.actionNames || []).length > 0 || m.configureActionLabel || m.hasReplyAction;
        if (m.resident || (some && !m.transient)) put(i, NM.Notifications.ExpiredRole); else model.expire(idx(i));
    }
    function close(i) { model.close(idx(i)) }
    function dismiss(i, m) { put(i, NM.Notifications.DismissedRole) }
    function configure(i) { model.configure(idx(i)) }
    function action(i, m, name) { model.invokeAction(idx(i), name, mode(m)) }
    function reply(i, m, text) { model.reply(idx(i), text, mode(m)) }
    function openUrl(i, m) { Qt.openUrlExternally(m.urls[0]); if (m.resident) put(i, NM.Notifications.ExpiredRole); else close(i) }
    function suspend(i) { model.suspendJob(idx(i)) }
    function resume(i) { model.resumeJob(idx(i)) }
    function kill(i) { model.killJob(idx(i)) }
    function focus(win) { if (g.plasmoid) g.plasmoid.forceActivateWindow(win) }
    // the notification's own action, or else the app's window
    function activate(i, m) {
        if (m.hasDefaultAction) { model.invokeDefaultAction(idx(i), mode(m)); return }
        const t = g.tasksModel;
        for (let r = 0; m.desktopEntry && r < t.rowCount(); ++r) {
            const x = t.index(r, 0);
            if (t.data(x, TaskManager.AbstractTasksModel.AppId) === m.desktopEntry + ".desktop") {
                t.requestActivate(t.data(x, TaskManager.AbstractTasksModel.IsGroupParent) ? t.index(0, 0, x) : x);
                if (!m.resident) close(i);
                return;
            }
        }
    }
}
