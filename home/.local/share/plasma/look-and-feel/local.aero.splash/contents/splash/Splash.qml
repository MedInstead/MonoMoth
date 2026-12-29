import QtQuick
Rectangle {
    id: root
    color: "#0b3a7a"
    Look { id: look }
    property int stage: 0
    readonly property var words: ["Starting up", "Starting up", "Blowing bubbles", "Polishing the glass", "Opening the windows", "Letting the light in", "Welcome"]
    onStageChanged: scene.pulse()
    Image { anchors.fill: parent; source: look.still; fillMode: Image.PreserveAspectCrop }
    Scene {
        id: scene
        anchors.fill: parent
        property real level: Math.min(1, root.stage / 6)
        Behavior on level { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        progress: Math.max(0.001, level)
        awake: true
        Component.onCompleted: arrive(500)
    }
    HT {
        readonly property real u: Math.min(root.width / 1920, root.height / 1080)
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.verticalCenter; topMargin: 150 * u }
        px: 28 * u; font.weight: Font.DemiBold
        text: root.words[Math.min(root.stage, 6)]
    }
}
