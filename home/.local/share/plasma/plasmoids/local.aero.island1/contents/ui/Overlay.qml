import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell
// Attached mode: a transparent surface at the top edge in which the notch grows into the panel.
Window {
    id: win
    required property var hud
    property int unread: 0
    property rect from: Qt.rect(900, 2, 130, 28)   // the closed notch, in screen coordinates
    property bool shown: false
    property bool byHover: false
    property real p: 0                              // 0 closed .. 1 open
    readonly property bool hovered: area.hovered
    readonly property bool typing: activeFocusItem !== null && activeFocusItem.cursorPosition !== undefined
    readonly property real fullW: 880
    readonly property real fullH: 470
    signal dismissed()

    width: 960; height: 520
    color: "transparent"
    flags: Qt.FramelessWindowHint
    visible: false
    LayerShell.Window.scope: "hud-island"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityOnDemand
    LayerShell.Window.activateOnShow: !byHover

    function expand(rect, hover) { from = rect; byHover = hover; wasActive = false; closing.stop(); visible = true; shown = true; opening.restart() }
    function collapse() { if (!shown) return; shown = false; opening.stop(); closing.restart() }
    property bool wasActive: false
    onActiveChanged: { if (active) wasActive = true; else if (wasActive && shown) dismissed() }

    NumberAnimation { id: opening; target: win; property: "p"; to: 1; duration: 340; easing.type: Easing.OutQuint }
    SequentialAnimation {
        id: closing
        NumberAnimation { target: win; property: "p"; to: 0; duration: 230; easing.type: Easing.InOutCubic }
        ScriptAction { script: win.visible = false }
    }

    Loader {
        id: blur
        source: "Blur.qml"
        onLoaded: {
            item.window = win;
            item.active = Qt.binding(() => win.hud.blur && win.hud.transparency > 0);
            item.x = Qt.binding(() => shape.l); item.width = Qt.binding(() => shape.w); item.height = Qt.binding(() => shape.h);
            item.radius = Qt.binding(() => shape.r); item.flare = Qt.binding(() => shape.f);
        }
    }
    function mix(a, b) { return a + (b - a) * p }
    readonly property real startX: width / 2 + (from.x + from.width / 2 - Screen.width / 2)
    MouseArea { anchors.fill: parent; onClicked: win.dismissed() }
    Notch {
        id: shape
        fill: win.hud.ground
        anchors.fill: parent
        cx: win.mix(win.startX, win.width / 2)
        w: win.mix(win.from.width, win.fullW)
        h: win.mix(44, win.fullH + 8)
        r: win.mix(18, 24)
        f: win.mix(7, 16)
    }
    Item {
        id: clipBox
        x: shape.l; y: 8; width: shape.w; height: shape.h - 8
        clip: true
        HoverHandler { id: area }
        MouseArea { anchors.fill: parent } // clicks on empty space inside must not close it
        PillContent { anchors.horizontalCenter: parent.horizontalCenter; y: 4; hud: win.hud; unread: win.unread; opacity: Math.max(0, 1 - win.p * 4); visible: opacity > 0 }
        Panel {
            hud: win.hud
            unfoldAnim: false
            width: 860; height: 446
            x: (parent.width - width) / 2; y: 8
            transformOrigin: Item.Top
            scale: 0.9 + 0.1 * win.p
            opacity: Math.max(0, (win.p - 0.35) / 0.65)
            enabled: win.shown
        }
    }
}
