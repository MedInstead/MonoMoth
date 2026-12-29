pragma ComponentBehavior: Bound
import QtQuick
Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#0b0b0d"
    property string message
    property bool busy: false
    property bool other: false               // typing a user name
    property bool leaving: false
    property int user: Math.max(0, userModel.lastIndex)
    property int sessionIndex: Math.max(0, sessionModel.lastIndex)
    readonly property real u: Math.min(width / 1920, height / 1080)
    readonly property var who: users.count > 0 ? users.itemAt(Math.min(user, users.count - 1)) : null
    readonly property string userName: other || !who ? nameField.text : who.name

    function submit() {
        if (busy || leaving) return;
        if (userName === "") { nameField.forceActiveFocus(); return }
        busy = true; message = ""; secret.shown = false; giveUp.restart();
        rest.forceActiveFocus();
        sddm.login(userName, secret.text, sessionIndex);
    }
    function again() { busy = false; secret.text = ""; secret.input.forceActiveFocus() }
    function wake() { scene.awake = true; doze.restart() }

    Connections {
        target: sddm
        function onLoginFailed() { root.message = "WRONG. THE DEAD KEEP THEIR SECRETS"; scene.deny(); root.again(); forget.restart() }
        function onLoginSucceeded() { root.leaving = true; scene.leave() }
        function onInformationMessage(message) { root.message = message }
    }
    Timer { id: giveUp; interval: 30000; onTriggered: if (root.busy && !root.leaving) root.again() }
    Timer { id: forget; interval: 3500; onTriggered: root.message = "" }
    Timer { id: doze; interval: 60000; running: true; onTriggered: if (secret.text === "") scene.awake = false }
    Timer { interval: 200; running: true; onTriggered: secret.input.forceActiveFocus() } // the window has no focus before this
    Timer { interval: 500; running: true; onTriggered: root.wake() }
    Loader { id: caps; source: "Caps.qml" }
    Repeater { id: users; model: userModel; Item { required property string name; required property string realName } }
    Repeater { id: sessions; model: sessionModel; Item { required property string name } }

    Loader { id: keys; z: 10; width: parent.width; anchors.bottom: parent.bottom; source: "Keys.qml"; readonly property real lift: item && item.activated ? item.height : 0 }

    Image { anchors.fill: parent; source: "still.jpg"; fillMode: Image.PreserveAspectCrop }
    Loader { anchors.fill: parent; source: "Film.qml" }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: root.wake()
        onPressed: root.wake()
        Item { id: rest }
        Scene {
            id: scene
            anchors.fill: parent
            typed: secret.text.length
            pointer: area.containsMouse ? Qt.point(area.mouseX, area.mouseY) : Qt.point(cx, cy + 330 * k)
            Component.onCompleted: arrive(1400)
        }
        Item {
            id: hud
            anchors.fill: parent
            opacity: 0
            transform: Translate { y: -keys.lift }
            Component.onCompleted: opacity = Qt.binding(() => root.leaving ? 0 : 1)
            Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutSine } }
            TimeBlock { k: root.u; now: scene.now; anchors { left: parent.left; bottom: parent.bottom; leftMargin: 70 * root.u; bottomMargin: 52 * root.u } }
            Secret {
                id: secret
                k: root.u
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 44 * root.u }
                focus: true
                wrong: scene.wrong
                hint: root.busy ? "LISTENING" : "WHISPER THE PASSWORD"
                onAccepted: root.submit()
                onTextChanged: root.wake()
                input.Keys.onPressed: event => {
                    root.wake(); event.accepted = false;
                    if (secret.text !== "" || root.other || users.count < 2) return;
                    if (event.key === Qt.Key_Left) { root.user = (root.user + users.count - 1) % users.count; event.accepted = true }
                    if (event.key === Qt.Key_Right) { root.user = (root.user + 1) % users.count; event.accepted = true }
                }
            }
            HT {
                px: 13 * root.u; font.letterSpacing: 2 * root.u
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 * root.u }
                color: scene.wrong ? "#ff4a4a" : "#f2f2f2"; opacity: 0.85
                text: [caps.item && caps.item.on ? "CAPS LOCK IS ON" : "", root.message].filter(Boolean).join("  /  ")
            }
            Column {
                anchors { right: parent.right; bottom: parent.bottom; rightMargin: 70 * root.u; bottomMargin: 52 * root.u }
                spacing: 18 * root.u
                HT { anchors.right: parent.right; visible: !nameField.visible; px: 19 * root.u; font.letterSpacing: 5 * root.u; text: root.who ? (root.who.realName || root.who.name).toUpperCase() : ""
                    MouseArea { anchors.fill: parent; enabled: users.count > 1; onClicked: root.user = (root.user + 1) % users.count } }
                TextInput {
                    id: nameField
                    visible: root.other || !root.who
                    anchors.right: parent.right; width: 420 * root.u; horizontalAlignment: TextInput.AlignRight; clip: true
                    color: "#f2f2f2"; selectionColor: "#60f2f2f2"; font { family: "JetBrainsMono Nerd Font"; pixelSize: 19 * root.u; letterSpacing: 2 * root.u }
                    onAccepted: secret.input.forceActiveFocus()
                    KeyNavigation.tab: secret.input
                    HT { anchors.right: parent.right; visible: parent.text === ""; px: 19 * root.u; opacity: 0.5; text: "USER NAME" }
                    Rectangle { anchors { left: parent.left; right: parent.right; top: parent.bottom; topMargin: 4 * root.u } height: 1; color: "#60f2f2f2" }
                }
                Loader { anchors.right: parent.right; source: "Power.qml"; visible: item !== null && item.has; onLoaded: item.k = Qt.binding(() => root.u) }
                Row {
                    anchors.right: parent.right; spacing: 14 * root.u
                    HBtn { px: 15 * root.u; visible: sessions.count > 1; label: sessions.count > 0 && sessions.itemAt(root.sessionIndex) ? sessions.itemAt(root.sessionIndex).name.toUpperCase() : ""; onClicked: root.sessionIndex = (root.sessionIndex + 1) % sessions.count }
                    HBtn { px: 15 * root.u; visible: keyboard.layouts.length > 1; label: visible ? String(keyboard.layouts[keyboard.currentLayout].longName).toUpperCase() : ""; onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length }
                    HBtn { px: 15 * root.u; visible: keys.status === Loader.Ready; label: "KEYS"; onClicked: { keys.item.activated = !keys.item.activated; secret.input.forceActiveFocus(); if (keys.item.activated) Qt.inputMethod.show() } }
                    HBtn { px: 15 * root.u; visible: root.who !== null; label: root.other ? "BACK" : "OTHER USER"; onClicked: { root.other = !root.other; (root.other ? nameField : secret.input).forceActiveFocus() } }
                }
                Row {
                    anchors.right: parent.right; spacing: 14 * root.u
                    HBtn { px: 15 * root.u; label: "SLEEP"; visible: sddm.canSuspend; onClicked: sddm.suspend() }
                    HBtn { px: 15 * root.u; label: "HIBERNATE"; visible: sddm.canHibernate; onClicked: sddm.hibernate() }
                    HBtn { px: 15 * root.u; label: "RESTART"; visible: sddm.canReboot; onClicked: sddm.reboot() }
                    HBtn { px: 15 * root.u; label: "SHUT DOWN"; visible: sddm.canPowerOff; onClicked: sddm.powerOff() }
                }
            }
        }
    }
}
