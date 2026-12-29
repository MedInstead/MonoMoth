// Runs inside KWin while a skull is waiting at a prompt. Reports where each eye should look, only when that changes.
const PID = @PID@, COLS = @COLS@, BUS = "@BUS@";
let win = null, last = "";
function side(d, other, near) { return Math.abs(d) <= Math.max(near, Math.abs(other) * 0.45) ? 1 : (d < 0 ? 0 : 2); }
function look(x, y, g) {
    const cw = g.width / COLS, ch = cw * 2.1;          // size of one character
    const dy = y - (g.y + 6.5 * ch);
    const l = x - (g.x + 12 * cw), r = x - (g.x + 21 * cw);
    return side(l, dy, 2.5 * cw) + "" + side(r, dy, 2.5 * cw) + "" + side(dy, Math.min(Math.abs(l), Math.abs(r)), 1.5 * ch);
}
function find() {
    const a = workspace.activeWindow;
    if (a && a.pid === PID) return a;
    const all = workspace.windowList().filter(w => w.pid === PID && w.normalWindow);
    return all.length ? all[all.length - 1] : null;
}
function update() {
    if (!win) { win = find(); if (!win) return; win.closed.connect(() => { win = null; }); }
    const s = look(workspace.cursorPos.x, workspace.cursorPos.y, win.clientGeometry);
    if (s !== last) { last = s; callDBus(BUS, "/gaze", "local.ash.Gaze", "Look", s); }
}
workspace.cursorPosChanged.connect(update);
update();
