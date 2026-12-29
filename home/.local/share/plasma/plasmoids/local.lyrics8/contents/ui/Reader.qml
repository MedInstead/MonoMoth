import QtQuick
// Shared by both layouts: which line to show, and what wheel and clicks do.
// The wheel reads through the lines without touching the song. Timed lyrics return to the song after a few seconds,
// or jump there when clicked; untimed ones stay where they are.
Item {
    id: reader
    required property var src
    property int browse: -1
    readonly property int live: src.local && src.synced ? src.line : -1
    readonly property int row: browse >= 0 ? browse : live
    readonly property bool title: row < 0                    // the song title comes before the first line
    readonly property string titleText: !src.local ? "" : src.track + (src.artist ? "  /  " + src.artist : "")
    property int way: 1                                      // 1: next line comes from below, -1: from above
    property real turned: 0
    // as slow as the song allows: under half the time until the next line
    readonly property int pace: { if (browse >= 0) return 260; const n = src.synced && row >= 0 ? src.lines[row + 1] : null; return n ? Math.max(180, Math.min(750, (n.t - src.lines[row].t) * 450)) : 750 }
    property var hit: (x, y) => -1                           // the line at a point, if it may be clicked
    clip: true
    function step(n) {
        const all = src.local ? src.lines : [];
        let i = row;
        while (n !== 0) {
            const d = n > 0 ? 1 : -1; let k = i + d;
            while (k >= 0 && k < all.length && !all[k].text) k += d; // skip blank lines
            if (k < 0 && !src.synced && i >= 0) { way = -1; browse = -1; return } // above the first line: the title again
            if (k < 0 || k >= all.length) break;
            i = k; n -= d;
        }
        if (i < 0 || i >= all.length) return;
        if (i !== row) { way = i > row ? 1 : -1; browse = i }
        if (browse >= 0 && src.synced) rest.restart();
    }
    Timer { id: rest; interval: 5000; onTriggered: { reader.way = reader.live >= reader.browse ? 1 : -1; reader.browse = -1 } }
    Connections { target: reader.src; function onLinesChanged() { rest.stop(); reader.browse = -1; reader.way = 1; reader.turned = 0 } }
    MouseArea {
        z: 1
        anchors.fill: parent; hoverEnabled: true
        function at(x, y) { return reader.src.synced && reader.src.canSeek ? reader.hit(x, y) : -1 }
        property int down: -1
        cursorShape: containsMouse && at(mouseX, mouseY) >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: e => { down = at(e.x, e.y); e.accepted = down >= 0 } // anything else belongs to the desktop
        onClicked: { if (down < 0 || down >= reader.src.lines.length) return; const t = reader.src.lines[down].t; rest.stop(); reader.src.seek(t); reader.browse = -1 }
        onWheel: e => { reader.turned -= e.angleDelta.y; const n = Math.trunc(reader.turned / 120); if (n !== 0) { reader.turned -= n * 120; reader.step(n) } }
    }
}
