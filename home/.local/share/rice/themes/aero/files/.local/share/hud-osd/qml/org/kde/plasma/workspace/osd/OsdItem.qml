// The volume and brightness popup of the Aero theme: a gel bar on glass.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
Item {
    id: root
    // Interface expected by plasmashell and the lock screen
    property int timeout: 1500
    property var osdValue
    property int osdMaxValue: 100
    property string osdAdditionalText: ""
    property string icon
    property bool showingProgress: false

    readonly property color ink: Kirigami.Theme.textColor
    readonly property color sky: Kirigami.Theme.hoverColor
    readonly property color sel: Kirigami.Theme.highlightColor
    readonly property real value: showingProgress ? (Number(osdValue) || 0) : 0
    readonly property real mark: 100 / Math.max(1, osdMaxValue)
    readonly property bool boosted: showingProgress && value > 100
    readonly property string title: /microphone|audio-input/.test(icon) ? "Microphone" : /audio/.test(icon) ? "Volume" : /keyboard/.test(icon) ? "Keyboard" : /brightness/.test(icon) ? "Brightness" : "Level"
    component Say: Text { textFormat: Text.PlainText; elide: Text.ElideRight; color: root.ink; font { family: "Exo 2"; pixelSize: 14; weight: Font.DemiBold } }

    implicitWidth: showingProgress ? 340 : Math.max(220, message.implicitWidth + 24)
    implicitHeight: showingProgress ? 60 : 38

    RowLayout {
        anchors { fill: parent; leftMargin: 10; rightMargin: 12 }
        visible: root.showingProgress
        spacing: 12
        Rectangle { // icon on a gel orb
            Layout.preferredWidth: 42; Layout.preferredHeight: 42; radius: 21
            border { width: 1; color: "#c0ffffff" }
            gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(root.sky, 1.15) } GradientStop { position: 0.47; color: Qt.tint(root.sel, Qt.alpha(root.sky, 0.45)) } GradientStop { position: 0.53; color: root.sel } GradientStop { position: 1; color: Qt.tint(root.sel, Qt.alpha(root.sky, 0.5)) } }
            Rectangle { x: 8; y: 2; width: 26; height: 14; radius: 7; gradient: Gradient { GradientStop { position: 0; color: "#a8ffffff" } GradientStop { position: 1; color: "#08ffffff" } } }
            Kirigami.Icon { anchors.centerIn: parent; width: 20; height: 20; source: root.icon; isMask: true; color: "#ffffff" }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5
            RowLayout {
                Layout.fillWidth: true
                Say { Layout.fillWidth: true; text: root.title + (root.boosted ? "  ·  boost" : root.osdAdditionalText ? "  ·  " + root.osdAdditionalText : "") }
                Say { text: Math.round(root.value) + "%"; font { family: "Michroma"; pixelSize: 13; weight: Font.Normal } }
            }
            Rectangle {
                id: track
                Layout.fillWidth: true; Layout.preferredHeight: 10; radius: 5
                color: Qt.alpha(root.ink, 0.18); border { width: 1; color: Qt.alpha(root.ink, 0.18) }
                Rectangle {
                    id: fill
                    width: root.value > 0 ? Math.max(10, track.width * Math.min(1, root.value / Math.max(1, root.osdMaxValue))) : 0
                    Behavior on width { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                    height: 10; radius: 5
                    gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(root.sky, 1.2) } GradientStop { position: 0.5; color: Qt.tint(root.sel, Qt.alpha(root.sky, 0.4)) } GradientStop { position: 1; color: root.sel } }
                    Rectangle { visible: root.boosted; x: track.width * root.mark; width: Math.max(0, fill.width - x); height: 10; radius: 5; color: Kirigami.Theme.negativeTextColor; opacity: 0.85 }
                    Rectangle { x: 3; y: 1.5; width: Math.max(0, parent.width - 6); height: 3; radius: 1.5; color: "#80ffffff" }
                }
                Rectangle { visible: root.osdMaxValue > 100; x: track.width * root.mark; y: -2; width: 1; height: 14; color: Qt.alpha(root.ink, 0.5) }
            }
        }
    }
    RowLayout {
        id: message
        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.width - 24)
        visible: !root.showingProgress
        spacing: 10
        Kirigami.Icon { Layout.preferredWidth: 20; Layout.preferredHeight: 20; visible: root.icon !== ""; source: root.icon; color: root.sel; isMask: true }
        Say { Layout.fillWidth: true; text: !root.showingProgress && root.osdValue !== undefined ? String(root.osdValue) : "" }
    }
}
