import QtQuick
import QtQuick.Window
// Lets the moth on the application launcher in this panel flap when the menu opens or closes. The button is KDE's own: for
// the length of the flap a drawn moth takes the place of its icon. With another icon, or if KDE changes something, nothing happens.
Item {
    id: hook
    visible: false
    property Item icon: null
    property Item button: null              // the launcher itself; knows whether its menu is open
    property int tries: 0
    function search(i, depth) {
        if (!i || depth > 18) return null;
        if (i.source !== undefined && String(i.source) === "monomoth-launcher") return i;
        const kids = i.children || [];
        for (let k = 0; k < kids.length; ++k) { const f = search(kids[k], depth + 1); if (f) return f }
        return null;
    }
    function find() {
        const w = hook.Window.window, i = w ? search(w.contentItem, 0) : null;
        let b = i; while (b && !(b.expanded !== undefined && b.compactRepresentation !== undefined)) b = b.parent;
        if (b) { icon = i; button = b }
    }
    function go() {
        const size = icon.paintedWidth || Math.min(icon.width, icon.height), at = icon.mapToItem(button, (icon.width - size) / 2, (icon.height - size) / 2);
        moth.width = size; moth.x = at.x; moth.y = at.y; moth.flap();
    }
    Timer { interval: hook.tries < 20 ? 1000 : 15000; repeat: true; triggeredOnStart: true; running: !hook.button; onTriggered: { hook.tries++; hook.find() } }
    Connections { target: hook.button; function onExpandedChanged() { if (hook.icon && String(hook.icon.source) === "monomoth-launcher") hook.go() } }
    Flap {
        id: moth
        parent: hook.button || hook        // not beside the icon: the layout there would push both around
        visible: busy && hook.icon !== null
        z: 1; height: width
    }
    Binding { target: hook.icon; when: moth.busy && hook.icon !== null; property: "opacity"; value: 0; restoreMode: Binding.RestoreBindingOrValue }
}
