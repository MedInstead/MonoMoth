import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell
// Notifications: the notch grows into them. Without a notch, or while the island is open, they float.
Window {
    id: win
    required property var hud
    property var svc: null
    property var rectOf: () => Qt.rect(900, 2, 130, 28)
    property bool floating: false
    property real floatY: 40
    property rect from: Qt.rect(900, 2, 130, 28)
    property int unread: 0
    readonly property int count: rep.count
    readonly property bool wanted: svc !== null && count > 0
    readonly property int most: 3
    property int replies: 0
    onRepliesChanged: if (replies === 0 && visible && active) giveBack.restart()
    Timer { id: giveBack; interval: 30; onTriggered: if (win.visible && win.wanted && win.replies === 0) { win.visible = false; win.visible = true } } // reply cancelled: return the keyboard to the app
    property real p: 0
    readonly property real cardW: 440
    property real bodyH: col.height
    readonly property bool hovered: area.hovered
    readonly property bool masked: blur.status === Loader.Ready
    readonly property color ground: { const a = 1 - hud.transparency / 100, b = 1 - Math.min(30, hud.transparency) / 100; return A.ground(floating ? b : a + (b - a) * p) } // never too see-through to read
    Behavior on p { NumberAnimation { duration: win.wanted ? 340 : 230; easing.type: win.wanted ? Easing.OutQuint : Easing.InOutCubic } }
    Behavior on bodyH { enabled: win.p === 1 && win.wanted; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    property real lastH: 0
    onWantedChanged: { if (wanted) { from = rectOf(); visible = true; p = 1 } else p = 0 }
    onPChanged: if (p === 0 && !wanted) { visible = false; replies = 0 }

    width: 480
    height: masked ? Math.min(1000, Screen.height || 1000) : box.y + box.height + 2 // only the card itself takes clicks
    color: "transparent"
    flags: Qt.FramelessWindowHint
    visible: false
    LayerShell.Window.scope: "hud-toasts"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop
    LayerShell.Window.exclusionZone: -1
    // never takes the keyboard, except while a reply is being written
    LayerShell.Window.keyboardInteractivity: replies > 0 ? LayerShell.Window.KeyboardInteractivityOnDemand : LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.activateOnShow: false

    function mix(a, b) { return a + (b - a) * p }
    onBodyHChanged: if (count > 0) lastH = bodyH
    readonly property real fullH: Math.max(count > 0 ? bodyH : lastH, 40) + (floating ? 0 : 6)
    Loader {
        id: blur
        source: "Blur.qml"
        onLoaded: {
            item.window = win; item.mask = true;
            item.active = Qt.binding(() => win.hud.blur && win.ground.a < 1);
            item.notch = Qt.binding(() => !win.floating);
            item.x = Qt.binding(() => box.x); item.y = Qt.binding(() => win.floating ? box.y : 0); item.width = Qt.binding(() => box.width); item.height = Qt.binding(() => win.floating ? box.height : shape.h);
            item.radius = Qt.binding(() => win.floating ? 16 : shape.r); item.flare = Qt.binding(() => shape.f);
        }
    }
    Notch {
        id: shape
        visible: !win.floating
        anchors.fill: parent
        fill: win.ground
        cx: win.mix(win.width / 2 + win.from.x + win.from.width / 2 - Screen.width / 2, win.width / 2)
        w: win.mix(win.from.width, win.cardW)
        h: win.mix(44, win.fullH + 8)
        r: win.mix(18, 20)
    }
    Rectangle { visible: win.floating; anchors.fill: box; radius: 16; gradient: Gloss { c: A.glass(Math.max(0.86, win.ground.a)) } border { width: 1; color: A.edge } opacity: win.p }
    Item {
        id: box
        x: win.floating ? (win.width - win.cardW) / 2 : shape.l
        y: win.floating ? win.floatY - 12 * (1 - win.p) : 8
        width: win.floating ? win.cardW : shape.w
        height: win.floating ? win.fullH : shape.h - 8
        clip: true
        HoverHandler { id: area }
        PillContent { visible: !win.floating && opacity > 0; anchors.horizontalCenter: parent.horizontalCenter; y: 4; hud: win.hud; unread: win.unread; opacity: Math.max(0, 1 - win.p * 4) }
        Column {
            id: col
            width: win.cardW; x: (parent.width - width) / 2; y: win.floating ? 0 : 4
            opacity: Math.max(0, (win.p - 0.35) / 0.65)
            Repeater {
                id: rep
                model: win.svc ? win.svc.model : null
                delegate: Column {
                    id: slot
                    required property var model
                    required property int index
                    width: win.cardW; visible: index < win.most
                    Rectangle { visible: slot.index > 0; x: 18; width: parent.width - 36; height: 1; color: A.wash(0.19) }
                    ToastCard {
                        objectName: "card" + slot.index
                        width: win.cardW; height: implicitHeight
                        svc: win.svc; row: slot.index
                        m: slot.model.modelData !== undefined ? slot.model.modelData : slot.model
                        active: win.visible && slot.visible; paused: win.hovered
                        onFocusWanted: { win.replies++; win.requestActivate() }
                        onReplyEnded: win.replies = Math.max(0, win.replies - 1)
                    }
                }
            }
            T { visible: win.count > win.most; width: win.cardW; height: 24; horizontalAlignment: Text.AlignHCenter; px: 11; dim: 0.6; text: "+ " + (win.count - win.most) + " MORE" }
        }
    }
}
