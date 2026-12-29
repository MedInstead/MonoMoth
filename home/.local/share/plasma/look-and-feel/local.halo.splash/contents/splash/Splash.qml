import QtQuick
Rectangle {
    id: root
    color: "#0b0b0d"
    property int stage: 0
    readonly property var words: ["WAKING THE DEAD", "WAKING THE DEAD", "LIGHTING THE HALO", "GATHERING FLOWERS", "OPENING THE WINDOWS", "SETTING THE TABLE", "WELCOME BACK"]
    onStageChanged: scene.pulse()
    Image { anchors.fill: parent; source: "still.jpg"; fillMode: Image.PreserveAspectCrop }
    Scene {
        id: scene
        anchors.fill: parent
        property real level: Math.min(1, root.stage / 6)
        Behavior on level { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        progress: Math.max(0.001, level)
        awake: true
        Component.onCompleted: arrive(500)
        // looks around while waiting
        Timer { running: true; repeat: true; interval: 1100; property int n: 0; onTriggered: { n++; scene.pointer = Qt.point(scene.cx + [500, -500, 0][n % 3] * scene.k, scene.cy + [120, 60, 330][n % 3] * scene.k) } }
    }
    HT {
        readonly property real u: Math.min(root.width / 1920, root.height / 1080)
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 58 * u }
        px: 16 * u; font.letterSpacing: 6 * u; opacity: 0.85
        text: root.words[Math.min(root.stage, 6)]
    }
}
