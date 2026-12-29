import QtQuick
// The subthemes: four accents, day or night, and the carousel with every look.
Row {
    id: looks
    required property var hud
    readonly property var st: hud.st
    spacing: 7
    function go(args) { looks.hud.run(args, () => looks.hud.refresh()) } // stays open, so the change is seen
    Repeater {
        model: [{ id: "blue", a: "#6fd3ff", b: "#1a78e0" }, { id: "red", a: "#ff9aa4", b: "#c81e36" }, { id: "green", a: "#8df0c0", b: "#14915c" }, { id: "black", a: "#9aa6ba", b: "#1c212c" }]
        Item {
            id: orb
            required property var modelData
            readonly property bool on: looks.st.accent === modelData.id
            width: 34; height: 34
            Rectangle { anchors.fill: parent; radius: 17; color: "transparent"; border { width: 2; color: orb.on ? A.sky : "transparent" } }
            Rectangle {
                anchors { fill: parent; margins: 4 } radius: 13
                gradient: Gloss { c: [Qt.lighter(orb.modelData.a, 1.12), Qt.tint(orb.modelData.b, Qt.rgba(1, 1, 1, 0.18)), orb.modelData.b, orb.modelData.a] }
                border { width: 1; color: Qt.darker(orb.modelData.b, 1.3) }
                scale: om.pressed ? 0.92 : om.containsMouse ? 1.1 : 1
                Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutBack } }
                Rectangle { x: 6; y: 2; width: parent.width - 12; height: 8; radius: 4; gradient: Gradient { GradientStop { position: 0; color: "#ccffffff" } GradientStop { position: 1; color: "#10ffffff" } } }
            }
            MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: if (!orb.on) looks.go(["accent", orb.modelData.id]) }
        }
    }
    Btn { anchors.verticalCenter: parent.verticalCenter; icon: looks.st.mode === "night" ? "weather-clear-night-symbolic" : "weather-clear-symbolic"; text: looks.st.mode === "night" ? "Night" : "Day"; onClicked: looks.go(["daynight"]) }
    Btn { anchors.verticalCenter: parent.verticalCenter; icon: "view-list-icons-symbolic"; text: "All looks"; onClicked: looks.hud.act("carousel") }
}
