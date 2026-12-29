pragma ComponentBehavior: Bound
import QtQuick
import org.kde.plasma.private.sessions
import org.kde.plasma.workspace.components as PW
import org.kde.plasma.workspace.keyboardlayout as Keyboards
import org.kde.kscreenlocker as ScreenLocker

// Halo lock screen. The unlocking logic follows Plasma 6.8's own LockScreenUi.qml and MainBlock.qml.
Item {
    id: root
    property bool debug: false
    property string notification
    signal clearPassword()
    signal notificationRepeated()
    // set by kscreenlocker
    property bool viewVisible: false

    implicitWidth: 800
    implicitHeight: 600

    property bool expectingPrompt: false     // both are set when an authenticator is selected
    property bool showPrompt: false
    property bool passwordField: true
    property bool noPassword: false          // let in without a password: ask for a key press
    property bool busy: false                // a password is being checked
    property bool opening: false
    property string pendingPassword          // typed before the checker was ready for it
    property bool asked: false               // the checker is waiting for a password
    property bool denied: false              // already shown as wrong, while PAM makes us wait
    readonly property bool shown: area.uiVisible
    readonly property real u: Math.min(width / 1920, height / 1080)
    readonly property bool art: {
        try { return String(wallpaper.configuration.VideoUrls).includes("ukdsnj7r2f") } catch (e) { return false }
    }

    function handleMessage(msg) {
        if (!msg) return;
        if (!notification) notification = msg;
        else if (notification.includes(msg)) notificationRepeated();
        else notification += "  /  " + msg;
        area.uiVisible = true;
    }
    function submit() {
        if (busy || opening || !shown || secret.text === "") return;
        const password = secret.text;
        secret.shown = false;
        rest.forceActiveFocus();             // Qt can crash when closing with a text field focused (QTBUG-55460)
        busy = true; giveUp.restart();
        if (asked) { asked = false; authenticator.respond(password) }
        else { pendingPassword = password; authenticator.startAuthenticating() }
    }
    function deliver() {                     // an answer nobody asked for would be lost
        asked = true;
        if (pendingPassword === "") return;
        const password = pendingPassword;
        pendingPassword = ""; asked = false;
        authenticator.respond(password);
    }
    function deny() {
        handleMessage("WRONG. THE DEAD KEEP THEIR SECRETS");
        scene.deny();
        secret.text = "";
        notificationRemoveTimer.restart();
    }
    function refocus() { busy = false; if (!opening) secret.input.forceActiveFocus() }
    function open() {
        if (opening) return;
        opening = true;
        rest.forceActiveFocus();
        scene.leave();
        failsafe.start();
    }
    onClearPassword: { secret.text = ""; refocus() }
    onNotificationRepeated: scene.pulse()

    // whatever the animation does, an unlocked screen opens
    Timer { id: failsafe; interval: 900; onTriggered: Qt.quit() }
    Timer { id: giveUp; interval: 20000; onTriggered: if (root.busy) { root.denied = false; root.pendingPassword = ""; root.clearPassword() } }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind != 0) return;           // from fingerprint or smartcard
            if (!root.denied) root.deny();
            root.denied = false; root.asked = false;
            root.clearPassword();
            authenticator.startAuthenticating();
        }
        function onLoginFailedDelayStarted(kind, which, wait) {
            if (kind == 0 && root.busy && !root.denied) { root.denied = true; root.deny() }
        }
        function onSucceeded() {
            authenticator.stopAuthenticating();     // ends all pending authentication
            if (!root.expectingPrompt || authenticator.hadPrompt) root.open();
            else { root.noPassword = true; area.uiVisible = true; rest.forceActiveFocus() }
        }
        function onInfoMessageChanged() { root.handleMessage(authenticator.infoMessage) }
        function onErrorMessageChanged() { root.handleMessage(authenticator.errorMessage) }
        function onPromptChanged() { root.handleMessage(authenticator.prompt); if (authenticator.prompt) root.deliver() }
        function onPromptForSecretChanged() {
            secret.shown = false;
            if (!root.busy && !root.opening) secret.input.forceActiveFocus();
            if (root.showPrompt) root.handleMessage(authenticator.promptForSecret);
            if (authenticator.promptForSecret) root.deliver();
        }
        function onNoninteractiveError(kind, which) { root.handleMessage(which.errorMessage); notificationRemoveTimer.restart() }
    }
    SessionManagement { id: session; onAboutToSuspend: root.clearPassword() }
    Loader { id: caps; source: "Caps.qml" }

    // the film's first frame, in front of the wallpaper (z -1000) until the film really plays
    Image {
        id: still
        z: -500; anchors.fill: parent; source: root.art ? "still.jpg" : ""; fillMode: Image.PreserveAspectCrop
        property bool playing: false
        opacity: playing ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 600 } }
        function moving(item) {
            if (!item) return false;
            if (item.sourceRect !== undefined && item.sourceRect.width > 0 && item.visible) return true;
            for (const c of item.children) if (moving(c)) return true;
            return false;
        }
        Timer { interval: 200; repeat: true; running: root.art && !still.playing; onTriggered: still.playing = still.moving(wallpaper) }
    }
    Rectangle { z: -3000; anchors.fill: parent; color: "#0b0b0d" }

    MouseArea {
        id: area
        property bool uiVisible: false
        property bool seenPositionChange: false
        readonly property bool blockUI: root.opening || root.busy || root.noPassword || (containsMouse && (secret.text.length > 0 || Keyboards.KWinVirtualKeyboard.visible))
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        focus: true
        onPressed: uiVisible = true
        onPositionChanged: { if (seenPositionChange) { uiVisible = true; if (!blockUI) fadeoutTimer.restart() } seenPositionChange = true }
        onUiVisibleChanged: {
            if (uiVisible) { Window.window.requestActivate(); if (!root.busy && !root.opening && !root.noPassword) secret.input.forceActiveFocus() }
            if (blockUI) fadeoutTimer.stop();
            else if (uiVisible) fadeoutTimer.restart();
            if (root.opening || root.noPassword) return;
            if (uiVisible) authenticator.startAuthenticating();
            else { root.asked = false; authenticator.stopAuthenticating() }
        }
        onBlockUIChanged: { if (blockUI) { fadeoutTimer.stop(); uiVisible = true } else fadeoutTimer.restart() }

        Timer { // keeps the backend active while the prompt is showing
            interval: 1000; repeat: true
            running: !authenticator.unlocked && area.uiVisible && !root.opening && !root.noPassword
            onTriggered: authenticator.startAuthenticating()
        }
        Timer { id: fadeoutTimer; interval: 10000; onTriggered: if (!area.blockUI) { secret.shown = false; area.uiVisible = false } }
        Timer { id: notificationRemoveTimer; interval: 3500; onTriggered: root.notification = "" }
        ScreenLocker.ActiveScreenMonitor {
            lockscreenState: ScreenLocker.LockscreenState
            window: area.Window.window
            onActiveChanged: if (!active) area.uiVisible = false
        }

        // Every key comes through here first. True: it only woke the screen.
        function wake(event) {
            if (event.key === Qt.Key_Escape) {
                if (root.busy || root.opening) return true;
                if (!uiVisible) return false;       // the locker turns the display off
                if (Keyboards.KWinVirtualKeyboard.visible) Keyboards.KWinVirtualKeyboard.active = false;
                if (!blockUI || secret.text.length > 0) { root.clearPassword(); uiVisible = false }
                return true;
            }
            const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
            const was = uiVisible;
            uiVisible = true;
            if (!blockUI) fadeoutTimer.restart();
            if (enter && root.noPassword) { root.open(); return true }
            return enter && !was;                   // Enter on a sleeping screen is not an empty password
        }
        Item { id: rest; Keys.onPressed: event => { event.accepted = area.wake(event) } }

        Scene {
            id: scene
            anchors.fill: parent
            awake: root.shown
            art: root.art
            typed: secret.text.length
            pointer: area.containsMouse && area.seenPositionChange ? Qt.point(area.mouseX, area.mouseY) : Qt.point(cx, cy + 330 * k)
            onFinished: Qt.quit()
            Component.onCompleted: arrive(1100)
        }

        TimeBlock {
            k: root.u; now: scene.now
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 70 * root.u; bottomMargin: 52 * root.u }
            opacity: root.opening ? 0 : root.shown ? 1 : config.alwaysShowClock && !config.hideClockWhenIdle ? 0.85 : 0
            Behavior on opacity { NumberAnimation { duration: 400 } }
        }

        Item { // everything that appears when someone is here
            id: hud
            anchors.fill: parent
            opacity: root.shown && !root.opening ? 1 : 0
            enabled: true                           // the field has to hear the first key while hidden
            transform: Translate { y: (1 - hud.opacity) * 14 * root.u }
            Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.InOutSine } }

            Secret {
                id: secret
                k: root.u
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 44 * root.u }
                visible: !root.noPassword && root.passwordField
                focus: true
                wrong: scene.wrong
                hint: root.denied ? "WAIT" : root.busy ? "LISTENING" : "WHISPER THE PASSWORD"
                text: PasswordSync.password
                onTextChanged: { if (PasswordSync.password !== text) PasswordSync.password = text; if (text !== "" && !area.uiVisible) area.uiVisible = true }
                onAccepted: root.submit()
                input.Keys.onPressed: event => { event.accepted = area.wake(event) }
                Connections { target: PasswordSync; function onPasswordChanged() { if (secret.text !== PasswordSync.password) secret.text = PasswordSync.password } }
            }
            HBtn { visible: root.noPassword; px: 20 * root.u; label: "ENTER"; anchors.centerIn: secret; onClicked: root.open() }
            HT {
                px: 13 * root.u; font.letterSpacing: 2 * root.u
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 * root.u }
                width: Math.min(implicitWidth, 900 * root.u); elide: Text.ElideRight; maximumLineCount: 1
                color: scene.wrong ? "#ff4a4a" : "#f2f2f2"; opacity: 0.85
                text: [caps.item && caps.item.on ? "CAPS LOCK IS ON" : "", root.notification.replace(/\s*\n\s*/g, "  /  ")].filter(Boolean).join("  /  ")
            }

            Column {
                anchors { right: parent.right; bottom: parent.bottom; rightMargin: 70 * root.u; bottomMargin: 52 * root.u }
                spacing: 18 * root.u
                Loader { anchors.right: parent.right; active: config.showMediaControls; source: "Media.qml"; visible: item !== null && item.has; onLoaded: item.k = Qt.binding(() => root.u) }
                HT { anchors.right: parent.right; px: 19 * root.u; font.letterSpacing: 5 * root.u; text: kscreenlocker_userName.toUpperCase() }
                Loader { anchors.right: parent.right; source: "Power.qml"; visible: item !== null && item.has; onLoaded: item.k = Qt.binding(() => root.u) }
                Row { // password, fingerprint, smartcard: only when there is a choice
                    anchors.right: parent.right; spacing: 14 * root.u; visible: types.count > 1
                    Repeater {
                        id: types
                        model: ScreenLocker.AuthenticatorModel
                        HBtn {
                            id: way
                            required property int type
                            required property bool passwordField
                            required property bool expectingPrompt
                            required property string tooltip
                            required property bool showPrompt
                            required property bool functional
                            px: 15 * root.u; label: tooltip.toUpperCase(); enabled: functional
                            onFunctionalChanged: if (!functional) { root.notification = ""; root.passwordField = false; root.handleMessage("THIS WAY IN IS BROKEN. TRY ANOTHER") }
                            function choose() { root.notification = ""; root.passwordField = passwordField; root.expectingPrompt = expectingPrompt; root.showPrompt = showPrompt }
                            onClicked: { authenticator.authenticator = type; choose() }
                            Component.onCompleted: if (authenticator.authenticator === type) choose()
                        }
                    }
                }
                Row {
                    anchors.right: parent.right; spacing: 14 * root.u
                    HBtn { px: 15 * root.u; visible: layouts.hasMultipleKeyboardLayouts; label: String(layouts.layoutNames.longName).toUpperCase(); onClicked: layouts.keyboardLayout.switchToNextLayout()
                        PW.KeyboardLayoutSwitcher { id: layouts; anchors.fill: parent; acceptedButtons: Qt.NoButton } }
                    HBtn { px: 15 * root.u; visible: Keyboards.KWinVirtualKeyboard.available; label: "KEYS"
                        onClicked: { if (Keyboards.KWinVirtualKeyboard.visible) Keyboards.KWinVirtualKeyboard.active = false; else { secret.input.forceActiveFocus(); Keyboards.KWinVirtualKeyboard.forceActivate() } } }
                    HBtn { px: 15 * root.u; label: "SLEEP"; visible: session.canSuspend; onClicked: session.suspend() }
                    HBtn { px: 15 * root.u; label: "HIBERNATE"; visible: session.canHibernate; onClicked: session.hibernate() }
                    HBtn { px: 15 * root.u; label: "SWITCH USER"; visible: session.canSwitchUser; onClicked: session.switchUser() }
                }
            }
        }
        Loader { active: root.viewVisible; source: "LockOsd.qml"; onLoaded: item.k = Qt.binding(() => root.u); anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 130 * root.u } }
    }
}
