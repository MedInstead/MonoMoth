import QtQuick
import QtQuick.Layouts
RowLayout {
    id: page
    required property var hud
    spacing: 18
    ColumnLayout {
        Layout.preferredWidth: 330; Layout.maximumWidth: 330; Layout.fillHeight: true
        spacing: 10
        Head { Layout.fillWidth: true; text: "TIMER" }
        T { Layout.alignment: Qt.AlignHCenter; text: page.hud.clock(page.hud.timerLeft); px: 44; strong: true; dim: page.hud.timerLeft > 0 ? 1 : 0.35 }
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6
            Repeater { model: [1, 5, 10, 25, 60]; Btn { required property int modelData; text: modelData + "m"; onClicked: page.hud.startTimer(modelData) } }
            Btn { text: "Stop"; enabled: page.hud.timerLeft > 0; onClicked: page.hud.timerEnd = 0 }
        }
        Head { Layout.fillWidth: true; text: "CALCULATOR" }
        Rectangle {
            Layout.fillWidth: true; height: 34; radius: 3; color: "#14f2f2f2"
            TextInput {
                id: calc
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter; clip: true
                color: "#f2f2f2"; font { family: res.font.family; pixelSize: 14 }
                onAccepted: if (text.trim()) page.hud.run(["calc", text.trim()], o => res.text = o)
                T { visible: !calc.text; height: parent.height; text: "12*3.5  or  5 km to miles"; px: 13; dim: 0.35 }
            }
        }
        T { id: res; Layout.fillWidth: true; text: "Press Enter to calculate"; px: 16; strong: true; wrapMode: Text.Wrap; maximumLineCount: 3 }
        Item { Layout.fillHeight: true }
    }
    ColumnLayout {
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: 10
        Head { Layout.fillWidth: true; text: "NOTES"; note: "SAVED AUTOMATICALLY" }
        Rectangle {
            Layout.fillWidth: true; Layout.fillHeight: true; radius: 3; color: "#14f2f2f2"
            Flickable {
                id: fl
                anchors { fill: parent; margins: 10 }
                clip: true; contentHeight: ed.height
                TextEdit {
                    id: ed
                    width: fl.width; height: Math.max(implicitHeight, fl.height)
                    color: "#f2f2f2"; selectionColor: "#727274"; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText
                    font { family: res.font.family; pixelSize: 13 }
                    text: page.hud.notes
                    onTextChanged: save.restart()
                    onCursorRectangleChanged: { const r = cursorRectangle; if (r.y < fl.contentY) fl.contentY = r.y; else if (r.y + r.height > fl.contentY + fl.height) fl.contentY = r.y + r.height - fl.height }
                    Timer { id: save; interval: 600; onTriggered: if (page.hud.notes !== ed.text) page.hud.notes = ed.text }
                    Component.onDestruction: if (page.hud && page.hud.notes !== text) page.hud.notes = text
                }
            }
            T { x: 10; y: 10; visible: !ed.text; text: "Write something down..."; px: 13; dim: 0.35 }
        }
    }
}
