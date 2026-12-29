import QtQuick
// Closed island: the song, the timer, or the clock.
Item {
    id: pill
    required property var hud
    property int unread: 0
    readonly property bool media: hud.playing && hud.track !== ""
    property date now: new Date()
    Timer { interval: 1000; repeat: true; running: pill.visible; triggeredOnStart: true; onTriggered: pill.now = new Date() }
    implicitWidth: r.implicitWidth
    implicitHeight: 28
    Row {
        id: r
        anchors.centerIn: parent
        spacing: 9
        T { visible: pill.hud.timerLeft > 0; text: pill.hud.clock(pill.hud.timerLeft); px: 13; font.family: A.title; color: A.accent; anchors.verticalCenter: parent.verticalCenter }
        T { text: Qt.formatTime(pill.now, "hh:mm"); px: pill.media ? 12 : 15; font { family: A.title; weight: Font.Normal } anchors.verticalCenter: parent.verticalCenter }
        T { visible: !pill.media; text: Qt.formatDate(pill.now, "ddd d MMM"); px: 11; strong: true; dim: 0.65; font.letterSpacing: 1.2; anchors.verticalCenter: parent.verticalCenter }
        Row {
            visible: pill.media
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater { model: 5; Rectangle {
                id: bar
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                width: 3; height: 5; radius: 1.5
                gradient: Gradient { GradientStop { position: 0; color: A.sky } GradientStop { position: 1; color: A.sel } }
                SequentialAnimation on height { running: pill.media; loops: Animation.Infinite
                    NumberAnimation { to: 14 - (bar.index % 3) * 3; duration: 300 + bar.index * 70; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 4; duration: 340 + bar.index * 50; easing.type: Easing.InOutSine } } } }
        }
        T { visible: pill.media; width: Math.min(implicitWidth, 240); text: pill.hud.track + (pill.hud.artist ? "  ·  " + pill.hud.artist : ""); px: 12; strong: true; anchors.verticalCenter: parent.verticalCenter }
        Rectangle { visible: pill.unread > 0; anchors.verticalCenter: parent.verticalCenter; width: Math.max(18, n.implicitWidth + 10); height: 18; radius: 9; gradient: Gloss { c: A.gel } T { id: n; anchors.centerIn: parent; text: pill.unread; px: 10; strong: true; color: A.lit } }
    }
}
