import QtQuick
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors
ColumnLayout {
    id: page
    required property var hud
    spacing: 10
    component Meter: RowLayout {
        id: mt
        property string label
        property string sensor
        property real full: 100
        property alias s: sn
        spacing: 12
        Sensors.Sensor { id: sn; sensorId: mt.sensor; updateRateLimit: 1000 }
        T { Layout.preferredWidth: 96; text: mt.label; px: 12; dim: 0.6 }
        Ticks { Layout.fillWidth: true; interactive: false; count: 50; max: mt.full; value: Number(sn.value) || 0 }
        T { Layout.preferredWidth: 90; horizontalAlignment: Text.AlignRight; text: sn.formattedValue || "--"; px: 12; strong: true }
    }
    component Graph: ColumnLayout {
        id: gr
        property string label
        property string sensor
        property real floor: 1
        property var hist: Array(60).fill(0)
        spacing: 4
        Sensors.Sensor { id: gs; sensorId: gr.sensor; updateRateLimit: 1000 }
        Timer { interval: 1000; repeat: true; running: gr.visible; onTriggered: { const h = gr.hist.slice(1); h.push(Number(gs.value) || 0); gr.hist = h } }
        RowLayout { T { text: gr.label; px: 11; dim: 0.6 } Item { Layout.fillWidth: true } T { text: gs.formattedValue || "--"; px: 11; strong: true } }
        Row {
            id: bars
            Layout.fillWidth: true; Layout.preferredHeight: 60
            readonly property real peak: Math.max(gr.floor, ...gr.hist)
            Repeater { model: 60; Item { required property int index; width: bars.width / 60; height: 60
                Rectangle { anchors.bottom: parent.bottom; width: 2; radius: 1; height: Math.max(1, 60 * gr.hist[parent.index] / bars.peak); color: A.sky; opacity: 0.25 + 0.75 * parent.index / 60 } } }
        }
    }
    Head { Layout.fillWidth: true; text: "SYSTEM"; note: "UPTIME " + (page.hud.st.uptime || "").toUpperCase() }
    Meter { Layout.fillWidth: true; label: "PROCESSOR"; sensor: "cpu/all/usage" }
    Meter { Layout.fillWidth: true; label: "TEMPERATURE"; sensor: "cpu/all/averageTemperature" }
    Meter { Layout.fillWidth: true; label: "MEMORY"; sensor: "memory/physical/usedPercent" }
    Meter { Layout.fillWidth: true; label: "SWAP"; sensor: "memory/swap/usedPercent" }
    Meter { Layout.fillWidth: true; label: "DISKS"; sensor: "disk/all/usedPercent" }
    Head { Layout.fillWidth: true; text: "LAST 60 SECONDS" }
    RowLayout {
        Layout.fillWidth: true
        spacing: 24
        Graph { Layout.fillWidth: true; Layout.preferredWidth: 1; label: "CPU"; sensor: "cpu/all/usage"; floor: 100 }
        Graph { Layout.fillWidth: true; Layout.preferredWidth: 1; label: "DOWNLOAD"; sensor: "network/all/download"; floor: 10240 }
        Graph { Layout.fillWidth: true; Layout.preferredWidth: 1; label: "UPLOAD"; sensor: "network/all/upload"; floor: 10240 }
    }
    Item { Layout.fillHeight: true }
}
