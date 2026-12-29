import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NM
Item {
    id: card
    required property var svc
    required property var m
    required property int row
    property bool active: true
    property bool paused: false
    property bool replying: false
    property bool leaving: false
    signal focusWanted()
    signal replyEnded()
    property bool counted: false
    onReplyingChanged: { if (replying) { counted = true; focusWanted() } else if (counted) { counted = false; replyEnded() } }
    readonly property bool job: m.type === NM.Notifications.JobType
    readonly property bool running: job && m.jobState !== NM.Notifications.JobStateStopped
    readonly property bool critical: !job && m.urgency === NM.Notifications.CriticalUrgency
    readonly property var names: m.actionNames || []
    readonly property var labels: m.actionLabels || []
    readonly property var urls: m.urls || []
    readonly property string preview: !job && urls.length > 0 && /\.(png|jpe?g|webp|gif|bmp)$/i.test(String(urls[0])) ? String(urls[0]) : ""
    readonly property int base: svc.popupTimeout + (urls.length > 0 ? 5000 : 0)
    readonly property int life: running ? (svc.permanentJobs ? 0 : base) : (m.timeout === undefined || m.timeout === -1 ? base : m.timeout)
    readonly property var stamp: m.updated
    onStampChanged: if (clock.running) clock.restart()
    implicitHeight: col.height + 24
    opacity: leaving ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: 150 } }
    property var after: null
    function leave(fn) { if (leaving) return; leaving = true; after = fn; bye.start() }
    Timer { id: bye; interval: 160; onTriggered: { const f = card.after; card.after = null; card.leaving = false; f() } }
    Timer { id: clock; interval: Math.max(1, card.life); running: card.active && !card.paused && !card.replying && card.life > 0 && !card.leaving
        onTriggered: card.leave(() => { if (card.running) card.svc.dismiss(card.row, card.m); else card.svc.expire(card.row, card.m) }) }
    property string nid: ""
    Component.onCompleted: { nid = String(m.notificationId || ""); svc.shown(row, m) }
    Component.onDestruction: { if (counted) { counted = false; replyEnded() } if (nid !== "" && svc) svc.gone(nid) }

    MouseArea { objectName: "cardArea"; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: e => { if (e.button === Qt.MiddleButton) { if (!card.running) card.leave(() => card.svc.close(card.row)) } else card.svc.activate(card.row, card.m) } }
    Rectangle { visible: card.critical; x: 6; y: 12; width: 3; height: parent.height - 24; color: "#f2f2f2"
        SequentialAnimation on opacity { running: card.critical; loops: Animation.Infinite; NumberAnimation { to: 0.25; duration: 600 } NumberAnimation { to: 1; duration: 600 } } }
    Column {
        id: col
        x: 18; y: 10; width: parent.width - 36; spacing: 8
        Item { // app name, line, buttons
            width: parent.width; height: 22
            Kirigami.Icon { id: ai; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; source: card.m.applicationIconName || "notifications" }
            T { id: an; x: 22; height: parent.height; width: Math.min(implicitWidth, 220); px: 11; dim: 0.7; font.letterSpacing: 2
                text: (card.critical ? "!! " : "// ") + String(card.m.applicationName || "SYSTEM").toUpperCase() + (card.m.originName ? " @ " + card.m.originName : "") }
            Rectangle { anchors { left: an.right; right: hb.left; margins: 8; verticalCenter: parent.verticalCenter } height: 1; color: "#30f2f2f2" }
            Row { id: hb; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4
                Btn { objectName: "configure"; visible: !!card.m.configurable; implicitWidth: 22; implicitHeight: 22; icon: "configure-symbolic"; iconSize: 12; onClicked: card.svc.configure(card.row) }
                Btn { objectName: "close"; implicitWidth: 22; implicitHeight: 22; icon: "window-close-symbolic"; iconSize: 12; onClicked: card.leave(() => { if (card.running) card.svc.dismiss(card.row, card.m); else card.svc.close(card.row) }) } }
        }
        Row {
            width: parent.width; spacing: 12
            Kirigami.Icon { id: pic; visible: !card.preview && !card.job && valid && !!source; width: 42; height: 42; source: card.m.image || card.m.iconName || "" }
            Column {
                width: parent.width - (pic.visible ? 54 : 0); spacing: 3
                T { width: parent.width; visible: text !== ""; px: 14; strong: true; text: String(card.m.summary || ""); wrapMode: Text.Wrap; maximumLineCount: 2 }
                T { width: parent.width; visible: text !== ""; px: 12; dim: 0.75; textFormat: Text.StyledText; linkColor: "#f2f2f2"; wrapMode: Text.Wrap; maximumLineCount: 5
                    text: String(card.m.body || "").replace(/<img[^>]*>/gi, "").replace(/\n/g, "<br/>"); onLinkActivated: l => Qt.openUrlExternally(l) }
            }
        }
        Rectangle { visible: card.preview !== ""; width: parent.width; height: 150; radius: 3; color: "#10f2f2f2"; clip: true
            Image { anchors { fill: parent; margins: 4 } source: card.preview; sourceSize.width: 800; fillMode: Image.PreserveAspectFit; asynchronous: true }
            MouseArea { anchors.fill: parent; onClicked: card.svc.openUrl(card.row, card.m) } }
        Item { visible: card.running; width: parent.width; height: 18
            Ticks { width: parent.width - 52; height: 18; interactive: false; value: card.m.percentage || 0; max: 100; count: 44 }
            T { anchors.right: parent.right; height: 18; px: 12; strong: true; text: (card.m.percentage || 0) + "%" } }
        Flow {
            visible: !card.replying && (card.names.length > 0 || !!card.m.hasReplyAction || card.running || card.urls.length > 0)
            width: parent.width; spacing: 6
            Btn { objectName: "reply"; visible: !!card.m.hasReplyAction; text: card.m.replyActionLabel || "Reply"; onClicked: { card.replying = true; field.forceActiveFocus() } }
            Repeater { model: card.names.length; Btn { required property int index; objectName: "action" + index; text: card.labels[index] || card.names[index]; onClicked: card.svc.action(card.row, card.m, card.names[index]) } }
            Btn { objectName: "open"; visible: card.urls.length > 0 && !card.running; text: "Open"; onClicked: card.svc.openUrl(card.row, card.m) }
            Btn { objectName: "pause"; visible: card.running && !!card.m.suspendable; text: card.m.jobState === NM.Notifications.JobStateSuspended ? "Resume" : "Pause"; onClicked: { if (card.m.jobState === NM.Notifications.JobStateSuspended) card.svc.resume(card.row); else card.svc.suspend(card.row) } }
            Btn { objectName: "cancel"; visible: card.running && !!card.m.killable; text: "Cancel"; onClicked: card.svc.kill(card.row) }
        }
        Row { visible: card.replying; width: parent.width; spacing: 6
            Rectangle { width: parent.width - send.width - 6; height: 30; radius: 3; color: "#14f2f2f2"; border { width: 1; color: "#45f2f2f2" }
                T { x: 10; height: parent.height; visible: field.text === ""; dim: 0.4; text: card.m.replyPlaceholderText || "Type a reply..." }
                TextInput { id: field; objectName: "field"; anchors { fill: parent; leftMargin: 10; rightMargin: 10 } clip: true; verticalAlignment: TextInput.AlignVCenter; color: "#f2f2f2"; selectionColor: "#80f2f2f2"; font { family: Kirigami.Theme.defaultFont.family; pixelSize: 12 }
                    onAccepted: { const s = text; if (s.trim() === "") return; card.replying = false; text = ""; card.svc.reply(card.row, card.m, s) } Keys.onEscapePressed: card.replying = false } }
            Btn { id: send; objectName: "send"; text: card.m.replySubmitButtonText || "Send"; on: field.text.trim() !== ""; enabled: on; onClicked: field.accepted() } }
    }
    Rectangle { // time left
        x: 18; anchors { bottom: parent.bottom; bottomMargin: 5 } height: 1; color: "#f2f2f2"; opacity: 0.55; visible: clock.running
        NumberAnimation on width { running: clock.running; from: card.width - 36; to: 0; duration: clock.interval }
    }
}
