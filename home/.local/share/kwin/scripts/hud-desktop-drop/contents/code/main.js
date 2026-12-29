// Companion of the HUD Desktop Switcher widget, which writes "zones" into this script's settings.
const drags = {};
function layout() {
    const p = String(readConfig("zones", "")).split(";");
    if (p.length < 3) return null;
    return { edge: p[0], zones: p.slice(1).map(z => z.split(",").map(Number)) };
}
function hit(l, pos) {
    if (!l) return -1;
    for (const d of workspace.stackingOrder) {
        if (!d.dock) continue;
        const g = d.frameGeometry, s = d.output.geometry;
        if (l.edge === "top" ? g.y !== s.y : g.y + g.height !== s.y + s.height) continue;
        if (pos.x < g.x || pos.x >= g.x + g.width || pos.y < g.y || pos.y >= g.y + g.height) continue;
        const x = pos.x - g.x;
        return l.zones.findIndex(z => x >= z[0] && x < z[0] + z[1]);
    }
    return -1;
}
function watch(w) {
    if (!w.normalWindow && !w.dialog) return;
    const id = String(w.internalId);
    w.interactiveMoveResizeStarted.connect(() => {
        if (!w.move) return;
        const g = w.frameGeometry;
        drags[id] = { l: layout(), over: -1, geo: { x: g.x, y: g.y, width: g.width, height: g.height } };
    });
    w.interactiveMoveResizeStepped.connect(() => {
        const s = drags[id];
        if (!s) return;
        const i = hit(s.l, workspace.cursorPos);
        if (i === s.over) return;
        s.over = i;
        if (i >= 0) callDBus("org.kde.plasmashell", "/org/kde/osdService", "org.kde.osdService", "showText", "virtual-desktops",
            i < workspace.desktops.length ? "Drop on desktop " + (i + 1) : "Drop on a new desktop");
    });
    w.interactiveMoveResizeFinished.connect(() => {
        const s = drags[id];
        if (!s) return;
        delete drags[id];
        const i = hit(s.l, workspace.cursorPos);
        if (i < 0) return;
        if (i >= workspace.desktops.length) workspace.createDesktop(workspace.desktops.length, "Desktop " + (workspace.desktops.length + 1));
        const target = workspace.desktops[Math.min(i, workspace.desktops.length - 1)];
        w.setMaximize(false, false); // undo the "maximize at top edge" gesture
        w.frameGeometry = s.geo;
        w.desktops = [target];
    });
    w.closed.connect(() => { delete drags[id] });
}
workspace.stackingOrder.forEach(watch);
workspace.windowAdded.connect(watch);
print("hud-desktop-drop loaded, zones:", readConfig("zones", "none"));
