// Personal HUD-style replacement for Plasma's volume / brightness display.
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

    readonly property color ink: "#f2f2f2"
    readonly property real value: showingProgress ? (Number(osdValue) || 0) : 0
    readonly property bool boosted: showingProgress && value > 100
    readonly property string title: {
        if (/microphone|audio-input/.test(icon)) return "MICROPHONE";
        if (/audio/.test(icon)) return "VOLUME";
        if (/keyboard/.test(icon)) return "KEYBOARD";
        if (/brightness/.test(icon)) return "BRIGHTNESS";
        return "LEVEL";
    }

    implicitWidth: showingProgress ? 340 : Math.max(220, message.implicitWidth + 24)
    implicitHeight: showingProgress ? 58 : 36

    ColumnLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 6; bottomMargin: 6 }
        visible: root.showingProgress
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Kirigami.Icon {
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
                source: root.icon
                color: root.ink
                isMask: true
            }
            Text {
                text: root.title
                textFormat: Text.PlainText
                color: root.ink
                font { family: Kirigami.Theme.defaultFont.family; pixelSize: 12; letterSpacing: 3; weight: Font.DemiBold }
            }
            Text {
                Layout.fillWidth: true
                text: root.boosted ? "/ BOOST" : (root.osdAdditionalText ? "/ " + root.osdAdditionalText : "")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.ink
                opacity: 0.55
                font { family: Kirigami.Theme.defaultFont.family; pixelSize: 11; letterSpacing: 1 }
            }
            Text {
                text: Math.round(root.value) + "%"
                textFormat: Text.PlainText
                color: root.ink
                font { family: Kirigami.Theme.defaultFont.family; pixelSize: 15; weight: Font.DemiBold }
            }
        }

        // One tick per 2.5%. Ticks past 100% are taller.
        Row {
            id: ticks
            Layout.fillWidth: true
            Layout.preferredHeight: 16
            readonly property int count: Math.max(1, Math.round(root.osdMaxValue / 2.5))
            readonly property real step: width / count
            Repeater {
                model: ticks.count
                Item {
                    required property int index
                    readonly property real threshold: (index + 1) * root.osdMaxValue / ticks.count
                    readonly property bool lit: root.value >= threshold - 1.25 && root.value > 0
                    readonly property bool extra: threshold > 100.01
                    width: ticks.step
                    height: ticks.height
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(2, Math.round(parent.width * 0.4))
                        height: parent.extra ? 16 : 10
                        color: root.ink
                        opacity: parent.lit ? 1 : 0.2
                        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                    }
                }
            }
        }
    }

    RowLayout {
        id: message
        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.width - 24)
        visible: !root.showingProgress
        spacing: 10
        Kirigami.Icon {
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            visible: root.icon !== ""
            source: root.icon
            color: root.ink
            isMask: true
        }
        Text {
            Layout.fillWidth: true
            text: !root.showingProgress && root.osdValue !== undefined ? String(root.osdValue) : ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.ink
            font { family: Kirigami.Theme.defaultFont.family; pixelSize: 13; letterSpacing: 1 }
        }
    }
}
