import QtQuick
import QtQuick.Layouts
RowLayout {
    id: page
    required property var hud
    property int shift: 0
    readonly property date now: hud.now
    readonly property date first: new Date(now.getFullYear(), now.getMonth() + shift, 1)
    readonly property int lead: (first.getDay() + 6) % 7
    spacing: 24
    ColumnLayout {
        Layout.preferredWidth: 270; Layout.maximumWidth: 270; Layout.fillHeight: true
        spacing: 4
        Head { Layout.fillWidth: true; text: "TIME" }
        T { text: Qt.formatTime(page.now, "h:mm:ss AP"); px: 34; strong: true }
        T { text: page.now.toLocaleDateString(Qt.locale("en_US"), "dddd, d MMMM yyyy"); px: 13; dim: 0.7 }
        Item { height: 10 }
        Head { Layout.fillWidth: true; text: "PROGRESS" }
        Repeater {
            model: ["DAY", "MONTH", "YEAR"]
            ColumnLayout {
                id: pr
                required property int index
                required property string modelData
                readonly property real v: {
                    const n = page.now, y = n.getFullYear(), m = n.getMonth(), d = n.getDate();
                    const [a, b] = [[new Date(y, m, d), new Date(y, m, d + 1)], [new Date(y, m, 1), new Date(y, m + 1, 1)], [new Date(y, 0, 1), new Date(y + 1, 0, 1)]][index];
                    return (n - a) / (b - a);
                }
                Layout.fillWidth: true
                spacing: 2
                RowLayout { T { text: pr.modelData; px: 11; dim: 0.6 } Item { Layout.fillWidth: true } T { text: Math.floor(pr.v * 100) + "%"; px: 11; strong: true } }
                Ticks { Layout.fillWidth: true; interactive: false; count: 40; value: pr.v }
            }
        }
        Item { Layout.fillHeight: true }
    }
    ColumnLayout {
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: 8
        Head {
            Layout.fillWidth: true; text: page.first.toLocaleDateString(Qt.locale("en_US"), "MMMM yyyy").toUpperCase()
            Btn { implicitHeight: 24; text: "<"; onClicked: page.shift-- }
            Btn { implicitHeight: 24; text: "Today"; enabled: page.shift !== 0; onClicked: page.shift = 0 }
            Btn { implicitHeight: 24; text: ">"; onClicked: page.shift++ }
        }
        GridLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            columns: 7; columnSpacing: 4; rowSpacing: 4; uniformCellWidths: true
            Repeater { model: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]; T { required property string modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: modelData; px: 11; dim: 0.5 } }
            Repeater {
                model: 42
                Rectangle {
                    required property int index
                    readonly property date day: new Date(page.first.getFullYear(), page.first.getMonth(), index - page.lead + 1)
                    readonly property bool mine: day.getMonth() === page.first.getMonth()
                    readonly property bool today: day.toDateString() === page.now.toDateString()
                    Layout.fillWidth: true; Layout.fillHeight: true
                    radius: 3; color: today ? "#e6f2f2f2" : (mine ? "#0ef2f2f2" : "transparent")
                    T { anchors.centerIn: parent; text: parent.day.getDate(); px: 13; strong: parent.today; color: parent.today ? "#141416" : "#f2f2f2"; dim: parent.mine ? 1 : 0.25 }
                }
            }
        }
    }
}
