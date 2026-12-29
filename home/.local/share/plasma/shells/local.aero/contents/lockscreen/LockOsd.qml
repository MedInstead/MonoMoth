import QtQuick
// Volume and brightness as a gel bar. The locker finds it by objectName and sets these properties.
Item {
    id: osd
    objectName: "onScreenDisplay"
    property int timeout: 1800
    property var osdValue: 0
    property int osdMaxValue: 100
    property string osdAdditionalText
    property string icon
    property bool showingProgress: false
    property real k: 1
    visible: false
    width: 420 * k; height: 48 * k
    function show() { visible = true; opacity = 1; gone.restart() }
    readonly property string what: /bright/.test(icon) ? "Brightness" : /mic/.test(icon) ? "Microphone" : /volume|audio/.test(icon) ? "Volume" : ""
    Look { id: look }
    Gel { anchors.fill: parent; radius: height / 2; a: look.pal.tray0; b: look.pal.tray1; c: look.pal.tray2; d: look.pal.tray3; shine: look.night ? 0.12 : 0.5; border { width: 1; color: look.pal.trayBorder } }
    Row {
        anchors.centerIn: parent; spacing: 14 * osd.k
        HT { px: 16 * osd.k; style: Text.Normal; color: look.pal.ink; visible: text !== ""; text: osd.what; anchors.verticalCenter: parent.verticalCenter }
        Rectangle { visible: osd.showingProgress; width: 200 * osd.k; height: 10 * osd.k; radius: height / 2; color: look.pal.track; anchors.verticalCenter: parent.verticalCenter
            Gel { width: Math.max(height, parent.width * Math.min(1, Number(osd.osdValue) / Math.max(1, osd.osdMaxValue))); height: parent.height; radius: height / 2; a: look.pal.fill0; b: look.pal.fill1; c: look.pal.fill2; d: look.pal.fill1 } }
        HT { px: 16 * osd.k; style: Text.Normal; color: look.pal.ink; text: osd.showingProgress ? osd.osdValue + "%" : String(osd.osdValue); anchors.verticalCenter: parent.verticalCenter }
    }
    SequentialAnimation { id: gone; PauseAnimation { duration: osd.timeout } NumberAnimation { target: osd; property: "opacity"; to: 0; duration: 220 } ScriptAction { script: osd.visible = false } }
}
