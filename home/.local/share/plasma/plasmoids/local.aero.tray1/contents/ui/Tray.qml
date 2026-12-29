import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
// Finds the stock tray in the same panel, folds it to nothing and lets others use it.
// Everything is put back when this widget goes away.
Item {
    id: t
    required property Item host             // any item in the panel window
    property bool on: true                  // false: hands the tray back
    property Item tray: null
    onOnChanged: if (!on) letGo()
    function letGo() {
        if (tray) { grid.transform = []; tray.Plasmoid.configuration.showAllItems = false }
        tray = null; popup = null; anchor = null;
    }
    readonly property Item grid: tray ? tray.visibleLayout : null
    readonly property var state_: tray ? tray.systemTrayState : null
    readonly property QtObject lay: tray ? tray.Layout : null
    property QtObject popup: null
    property Item anchor: null              // the popup opens above this

    function look(item, depth) {
        if (!item || depth > 14) return null;
        if (item.systemTrayState !== undefined && item.visibleLayout !== undefined) return item;
        for (const c of item.children) { const f = look(c, depth + 1); if (f) return f }
        return null;
    }
    function find() {
        let top = host; while (top && top.parent) top = top.parent;
        const f = look(top, 0);
        if (!f) return;
        for (const c of f.children) for (const d of (c.data ?? [])) if (d && d.objectName === "popupWindow") popup = d;
        tray = f;
        f.visibleLayout.transform = [nudge];
        f.Plasmoid.configuration.showAllItems = true;   // we decide what is pinned, so we need to see everything
    }
    Timer { interval: 400; repeat: true; triggeredOnStart: true; running: t.on && !t.tray; onTriggered: t.find() }

    Binding { target: t.lay; when: t.lay !== null; property: "minimumWidth"; value: 0; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: t.lay; when: t.lay !== null; property: "preferredWidth"; value: 0; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: t.lay; when: t.lay !== null; property: "maximumWidth"; value: 0; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: t.tray; when: t.tray !== null; property: "opacity"; value: 0; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: t.tray; when: t.tray !== null; property: "clip"; value: true; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: t.grid; when: t.grid !== null; property: "cacheBuffer"; value: 4000; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: t.popup; when: t.popup !== null && t.anchor !== null; property: "visualParent"; value: t.anchor; restoreMode: Binding.RestoreBindingOrValue }


    Translate { id: nudge }
    // The stock item, moved under "cell" first so that its menus open in the right place
    function item(i, cell) {
        const l = grid ? grid.itemAtIndex(i) : null;
        if (!l || !l.item) return null;
        if (cell) { nudge.x = 0; nudge.x = cell.mapToItem(grid, 0, 0).x - l.mapToItem(grid, 0, 0).x + (cell.width - l.width) / 2 }
        return l.item;
    }
}
