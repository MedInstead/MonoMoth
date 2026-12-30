import QtQuick
import QtQuick.Window
// Smaller window previews for the taskbar that shares this panel. KDE's taskbar has their size built in, so this only swaps
// the picture card inside its popup, while it runs. If KDE changes something here, its own previews simply stay.
Item {
    id: hook
    visible: false
    property var done: []
    property int tries: 0
    function looks(i) { return i && i.tooltipInstanceMaximumWidth !== undefined && i.blockingUpdates !== undefined && i.windows !== undefined && i.sourceComponent !== undefined }
    function search(i, depth, out) {
        if (!i || depth > 16) return;
        for (const c of [i, i.mainItem]) if (looks(c) && out.indexOf(c) < 0) out.push(c);
        const kids = i.children || [];
        for (let k = 0; k < kids.length; ++k) search(kids[k], depth + 1, out);
    }
    function take() {
        const w = hook.Window.window, found = [];
        if (w) search(w.contentItem, 0, found);
        for (const d of found) {
            if (done.some(x => x.item === d)) continue;
            const own = d.sourceComponent; // stays for apps that are not running
            d.sourceComponent = Qt.binding(() => d.isWin && small.status === Component.Ready ? small : own);
            done = done.concat([{ item: d, own: own }]);
        }
    }
    readonly property Component small: Qt.createComponent("Preview.qml")
    Component.onCompleted: if (small.status === Component.Error) console.warn("Window previews: KDE's own are used.", small.errorString())
    Timer { interval: hook.tries < 20 ? 1000 : 15000; repeat: true; running: true; onTriggered: { hook.tries++; hook.done = hook.done.filter(x => x.item); if (hook.done.length < 2) hook.take() } }
    Component.onDestruction: { for (const x of done) if (x.item) x.item.sourceComponent = x.own }
}
