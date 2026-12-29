import QtQuick
// The password line, one skull for every letter
FocusScope {
    id: s
    property real k: 1
    property alias text: input.text
    property alias input: input
    property bool wrong: false
    property bool shown: false              // reveal the letters
    property string hint: "WHISPER THE PASSWORD"
    signal accepted()
    width: 500 * k; height: 52 * k
    Rectangle { anchors.fill: parent; color: "#d0070709" }
    Repeater { // corner brackets
        model: 4
        Item {
            required property int index
            x: index % 2 ? s.width : 0; y: index > 1 ? s.height : 0
            Rectangle { x: parent.index % 2 ? -width : 0; y: parent.index > 1 ? -height : 0; width: 16 * s.k; height: Math.max(1, 2 * s.k); color: s.wrong ? "#ff4a4a" : "#f2f2f2" }
            Rectangle { x: parent.index % 2 ? -width : 0; y: parent.index > 1 ? -height : 0; width: Math.max(1, 2 * s.k); height: 16 * s.k; color: s.wrong ? "#ff4a4a" : "#f2f2f2" }
        }
    }
    HT { anchors.centerIn: parent; visible: input.text === ""; px: 14 * s.k; font.letterSpacing: 4 * s.k; text: s.hint; opacity: 0.6
        SequentialAnimation on opacity { running: s.visible; loops: Animation.Infinite; NumberAnimation { to: 0.45; duration: 1500; easing.type: Easing.InOutSine } NumberAnimation { to: 0.85; duration: 1500; easing.type: Easing.InOutSine } } }
    TextInput {
        id: input
        objectName: "password"
        anchors { fill: parent; leftMargin: 52 * s.k; rightMargin: 52 * s.k }
        focus: true; clip: true
        horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter
        echoMode: s.shown ? TextInput.Normal : TextInput.Password
        passwordCharacter: "\uEE15"; passwordMaskDelay: 0
        inputMethodHints: Qt.ImhHiddenText | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
        color: s.wrong ? "#ff4a4a" : "#f2f2f2"
        selectionColor: "#60f2f2f2"
        font { family: "JetBrainsMono Nerd Font"; pixelSize: 24 * s.k; letterSpacing: s.shown ? 1 : 11 * s.k }
        cursorDelegate: Rectangle { visible: input.text !== "" && input.activeFocus; width: Math.max(1, 1.5 * s.k); color: "#90f2f2f2" }
        onAccepted: s.accepted()
        Accessible.name: "Password"
    }
    HT { // reveal
        visible: input.text !== ""
        anchors { right: parent.right; rightMargin: 16 * s.k; verticalCenter: parent.verticalCenter }
        px: 18 * s.k; opacity: eye.containsMouse ? 1 : 0.5; text: s.shown ? "\u25C9" : "\u25CE"
        MouseArea { id: eye; anchors.fill: parent; anchors.margins: -10 * s.k; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { s.shown = !s.shown; input.forceActiveFocus() } }
    }
}
