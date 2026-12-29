import QtQuick
// The password field: a glass pill with a gel arrow
FocusScope {
    id: s
    property real k: 1
    property alias text: input.text
    property alias input: input
    property bool wrong: false
    property bool shown: false              // reveal the letters
    property string hint: "Password"
    signal accepted()
    width: 380 * k; height: 48 * k
    Look { id: look }
    Rectangle {
        anchors.fill: parent; radius: height / 2; antialiasing: true
        color: look.night ? "#c0070c18" : "#f0ffffff"
        border { width: (input.activeFocus ? 2 : 1) * s.k; color: s.wrong ? look.pal.bad : input.activeFocus ? look.pal.glow : look.pal.fieldBorder }
        Behavior on border.color { ColorAnimation { duration: 160 } }
        Rectangle { x: parent.radius * 0.6; y: 2 * s.k; width: parent.width - parent.radius * 1.2; height: 5 * s.k; radius: height / 2; color: look.night ? "#40000000" : "#120b1a3a" }
    }
    HT { anchors { left: parent.left; leftMargin: 24 * s.k; verticalCenter: parent.verticalCenter } visible: input.text === ""; px: 17 * s.k; style: Text.Normal; color: look.pal.muted; text: s.hint }
    TextInput {
        id: input
        objectName: "password"
        anchors { fill: parent; leftMargin: 24 * s.k; rightMargin: 92 * s.k }
        focus: true; clip: true
        verticalAlignment: TextInput.AlignVCenter
        echoMode: s.shown ? TextInput.Normal : TextInput.Password
        passwordCharacter: "\u25CF"; passwordMaskDelay: 0
        inputMethodHints: Qt.ImhHiddenText | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
        color: s.wrong ? look.pal.bad : look.pal.ink
        selectionColor: look.pal.sky
        font { family: "Exo 2"; pixelSize: 18 * s.k; letterSpacing: s.shown ? 0 : 4 * s.k }
        cursorDelegate: Rectangle { visible: input.activeFocus && input.text !== ""; width: Math.max(1, 1.5 * s.k); color: look.pal.accent }
        onAccepted: s.accepted()
        Accessible.name: "Password"
    }
    HT { // reveal
        visible: input.text !== ""
        anchors { right: go.left; rightMargin: 12 * s.k; verticalCenter: parent.verticalCenter }
        px: 19 * s.k; style: Text.Normal; font.family: "JetBrainsMono Nerd Font"; color: look.pal.accent; opacity: eye.containsMouse ? 1 : 0.6; text: s.shown ? "\u{F0209}" : "\u{F0208}"
        MouseArea { id: eye; anchors.fill: parent; anchors.margins: -8 * s.k; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { s.shown = !s.shown; input.forceActiveFocus() } }
    }
    Gel {
        id: go
        anchors { right: parent.right; rightMargin: 5 * s.k; verticalCenter: parent.verticalCenter }
        width: 38 * s.k; height: width; radius: width / 2
        a: look.pal.fill0; b: look.pal.fill1; c: look.pal.fill2; d: look.pal.fill1
        border { width: 1; color: "#c0ffffff" }
        scale: gm.pressed ? 0.92 : gm.containsMouse ? 1.06 : 1
        Behavior on scale { NumberAnimation { duration: 110 } }
        HT { anchors.centerIn: parent; px: 21 * s.k; font.family: "JetBrainsMono Nerd Font"; text: "\u{F0054}" }
        MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.accepted() }
    }
}
