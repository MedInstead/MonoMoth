import QtQuick
// Several centred lines: the one being sung in the middle, the others smaller and fading towards the edges.
// As many as the height allows, so it works as a thin strip and as a tall box.
Reader {
    id: view
    property int fontSize: 22
    property int background: 0
    hit: (x, y) => {
        const p = mapToItem(col, x, y), it = col.childAt(p.x, p.y);
        if (!it || it.index === undefined || (it.index === live && browse < 0) || !src.lines[it.index].text || it.opacity < 0.08) return -1;
        return Math.abs(p.x - col.width / 2) < it.contentWidth * it.scale / 2 + 12 ? it.index : -1;
    }
    Rectangle { anchors.fill: parent; radius: 4; color: "#0b0b0d"; opacity: view.background / 100 }
    onRowChanged: place()
    onHeightChanged: jump()
    onWidthChanged: Qt.callLater(jump)
    function target() { const it = row < 0 ? head : rep.itemAt(row); return it ? height / 2 - (it.y + it.height / 2) : col.y }
    function place() { glide.stop(); glide.to = target(); glide.duration = pace; glide.start() }
    function jump() { if (typeof target !== "function") return; glide.stop(); col.y = target() }
    NumberAnimation { id: glide; target: col; property: "y"; easing.type: Easing.OutCubic }
    Connections { target: view.src; function onLinesChanged() { Qt.callLater(view.jump); appear.restart() } }
    NumberAnimation { id: appear; target: col; property: "opacity"; from: 0; to: 1; duration: 600; easing.type: Easing.InOutSine }
    component Row_: T {
        property bool now: false
        property real base: 0.55
        // fades out before the edge, so no line is ever cut in half
        readonly property real far: Math.abs(col.y + y + height / 2 - view.height / 2) / Math.max(1, view.height / 2 - height * 0.4)
        width: col.width
        horizontalAlignment: Text.AlignHCenter
        px: view.fontSize; wrapMode: Text.Wrap; elide: Text.ElideNone
        style: Text.Outline; styleColor: "#90000000"
        scale: now ? 1 : 0.8
        property real lit: now ? 1 : base
        opacity: now ? lit : lit * Math.max(0, 1 - far * far)
        Behavior on scale { NumberAnimation { duration: view.pace; easing.type: Easing.OutCubic } }
        Behavior on lit { NumberAnimation { duration: view.pace; easing.type: Easing.InOutSine } }
    }
    Column {
        id: col
        objectName: "column"
        x: 12; width: parent.width - 24
        spacing: Math.round(view.fontSize * 0.15)
        onHeightChanged: Qt.callLater(view.jump)
        Row_ { id: head; objectName: "head"; text: view.titleText; now: view.row < 0; base: 0.35; strong: true }
        Repeater {
            id: rep
            model: view.src.local ? view.src.lines : []
            Row_ {
                required property var modelData
                required property int index
                objectName: "line" + index
                text: modelData.text || (view.src.synced ? "· · ·" : " ")
                now: index === view.row
                strong: true
                base: modelData.head ? 0.35 : 0.55
            }
        }
    }
}
