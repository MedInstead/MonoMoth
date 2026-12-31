import QtQuick
// What the closed island shows: song, timer, notifications or idle text.
Item {
    id: pill
    required property var hud
    property int unread: 0
    readonly property bool media: hud.playing && hud.track !== ""
    implicitWidth: r.implicitWidth
    implicitHeight: 28
    Row {
        id: r
        anchors.centerIn: parent
        spacing: 9
        Row { // decorative bars, moving only while music plays
            visible: pill.media
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater { model: 4; Rectangle {
                id: bar
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                width: 2; height: 5; color: "#f2f2f2"
                SequentialAnimation on height { running: pill.media && !pill.hud.gaming; loops: Animation.Infinite
                    NumberAnimation { to: 13 - (bar.index % 3) * 2; duration: 300 + bar.index * 70; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 4; duration: 340 + bar.index * 50; easing.type: Easing.InOutSine } } } }
        }
        T { visible: pill.hud.timerLeft > 0; text: pill.hud.clock(pill.hud.timerLeft); px: 13; strong: true; anchors.verticalCenter: parent.verticalCenter }
        T { width: Math.min(implicitWidth, 240); visible: pill.media || pill.hud.timerLeft === 0; text: pill.media ? pill.hud.track + (pill.hud.artist ? "  /  " + pill.hud.artist : "") : pill.hud.idleArt; px: pill.media ? 12 : 13; font.features: pill.media ? ({}) : ({ "calt": 0, "liga": 0 }); dim: pill.media ? 1 : 0.85; anchors.verticalCenter: parent.verticalCenter }
        T { visible: pill.unread > 0; text: "[" + pill.unread + "]"; px: 12; strong: true; anchors.verticalCenter: parent.verticalCenter }
    }
}
