import QtQuick
// Picks the layout. Automatic: one line for timed lyrics (and for the title of songs without lyrics), several for untimed.
Item {
    id: lay
    required property var src
    property bool autoLayout: true
    property bool oneLine: false
    property int oneSize: 24
    property int oneBackground: 0
    property int multiSize: 22
    property int multiBackground: 0
    readonly property bool thin: autoLayout ? (src.synced || src.lines.length === 0) : oneLine
    readonly property Item view: loader.item
    Loader {
        id: loader
        anchors.fill: parent
        sourceComponent: lay.thin ? one : several
        onLoaded: fade.restart()
        NumberAnimation { id: fade; target: loader; property: "opacity"; from: 0; to: 1; duration: 500; easing.type: Easing.InOutSine }
    }
    Component { id: one; OneLine { src: lay.src; fontSize: lay.oneSize; background: lay.oneBackground } }
    Component { id: several; LyricsView { src: lay.src; fontSize: lay.multiSize; background: lay.multiBackground } }
}
