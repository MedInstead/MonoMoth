// Runs inside KWin while an aquarium waits at a prompt: tells it over which character the pointer is, only when that changes.
const PID = @PID@, COLS = @COLS@, BUS = "@BUS@";
let win = null, last = "";
function find() {
    const a = workspace.activeWindow;
    if (a && a.pid === PID) return a;
    const all = workspace.windowList().filter(w => w.pid === PID && w.normalWindow);
    return all.length ? all[all.length - 1] : null;
}
function update() {
    if (!win) { win = find(); if (!win) return; win.closed.connect(() => { win = null; }); }
    const g = win.clientGeometry, cw = g.width / COLS, x = Math.floor((workspace.cursorPos.x - g.x) / cw), y = Math.floor((workspace.cursorPos.y - g.y) / (cw * 2.1));
    const s = x < 0 || y < 0 || x >= COLS || workspace.cursorPos.y > g.y + g.height ? "-1 -1" : x + " " + y;
    if (s !== last) { last = s; callDBus(BUS, "/tank", "local.aero.Tank", "Look", s); }
}
workspace.cursorPosChanged.connect(update);
update();
