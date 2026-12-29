import QtQuick
// Only the line being sung, centred. Untimed lyrics are read with the wheel; without lyrics, the song title.
Reader {
    id: one
    property int fontSize: 24
    property int background: 0
    readonly property string text: title ? titleText : (src.lines[row] ? src.lines[row].text || "· · ·" : "")
    hit: (x, y) => browse >= 0 && Math.abs(x - width / 2) < pool[current].contentWidth / 2 + 16 ? browse : -1
    // Three lines take turns, so one can still be fading out when the next change comes
    property int current: 0
    readonly property var pool: [a, b, c]
    onTextChanged: Qt.callLater(swap)
    onBrowseChanged: Qt.callLater(swap)
    function swap() {
        if (!pool[current] || typeof pool[current].leave !== "function") return; // this view is closing
        const o = title ? 0.6 : browse >= 0 ? 0.8 : 1;
        if (pool[current].text === text) { pool[current].settle(o); return }
        pool[current].leave(pace, way);
        current = (current + 1) % 3;
        pool[current].enter(text, o, pace, way);
        if (browse < 0) way = 1;
    }
    Component.onCompleted: swap()
    Rectangle { anchors.fill: parent; radius: 4; color: "#0b0b0d"; opacity: one.background / 100 }
    component Line: T {
        id: ln
        property real rise: Math.min(26, one.height * 0.4)
        x: 12; width: one.width - 24; height: one.height
        horizontalAlignment: Text.AlignHCenter
        px: one.fontSize; strong: true
        fontSizeMode: Text.Fit; minimumPixelSize: 9        // long lines shrink
        style: Text.Outline; styleColor: "#90000000"
        opacity: 0
        function enter(s, o, ms, way) { go.stop(); text = s; opacity = 0; y = rise * way; scale = 0.965; go.fade = o; go.toY = 0; go.toScale = 1; go.ms = ms; go.ease = Easing.OutCubic; go.start() }
        function settle(o) { if (opacity === o && !go.running) return; go.stop(); go.fade = o; go.toY = 0; go.toScale = 1; go.ms = 300; go.ease = Easing.OutCubic; go.start() }
        function leave(ms, way) { go.stop(); go.fade = 0; go.toY = -rise * way; go.toScale = 0.965; go.ms = ms; go.ease = Easing.InOutSine; go.start() }
        ParallelAnimation {
            id: go
            property real fade: 1
            property real toY: 0
            property real toScale: 1
            property int ms: 600
            property int ease: Easing.OutCubic
            NumberAnimation { target: ln; property: "opacity"; to: go.fade; duration: go.fade > 0 ? go.ms : go.ms * 0.7; easing.type: Easing.InOutSine }
            NumberAnimation { target: ln; property: "y"; to: go.toY; duration: go.ms; easing.type: go.ease }
            NumberAnimation { target: ln; property: "scale"; to: go.toScale; duration: go.ms; easing.type: go.ease }
        }
    }
    Line { id: a; objectName: "l0" }
    Line { id: b; objectName: "l1" }
    Line { id: c; objectName: "l2" }
}
