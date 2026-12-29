import QtQuick
// Volume and brightness, drawn as ticks. The locker finds it by objectName and sets these properties.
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
    width: 420 * k; height: 40 * k
    function show() { visible = true; opacity = 1; gone.restart() }
    readonly property string what: /bright/.test(icon) ? "LIGHT" : /mic/.test(icon) ? "MIC" : /volume|audio/.test(icon) ? "VOL" : ""
    Rectangle { anchors.fill: parent; color: "#d0070709"; border { width: 1; color: "#30f2f2f2" } }
    Row {
        anchors.centerIn: parent; spacing: 14 * osd.k
        HT { px: 13 * osd.k; font.letterSpacing: 3 * osd.k; opacity: 0.7; visible: text !== ""; text: osd.what; anchors.verticalCenter: parent.verticalCenter }
        Row { visible: osd.showingProgress; spacing: 4 * osd.k; anchors.verticalCenter: parent.verticalCenter
            Repeater { model: 40; Rectangle { required property int index; width: Math.max(1, 2 * osd.k); height: 14 * osd.k; color: "#f2f2f2"; opacity: index < Number(osd.osdValue) / Math.max(1, osd.osdMaxValue) * 40 ? 0.95 : 0.22 } } }
        HT { px: 13 * osd.k; text: osd.showingProgress ? osd.osdValue + "%" : String(osd.osdValue); anchors.verticalCenter: parent.verticalCenter }
    }
    SequentialAnimation { id: gone; PauseAnimation { duration: osd.timeout } NumberAnimation { target: osd; property: "opacity"; to: 0; duration: 220 } ScriptAction { script: osd.visible = false } }
}
