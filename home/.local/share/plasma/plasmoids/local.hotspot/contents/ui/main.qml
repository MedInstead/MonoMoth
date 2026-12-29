import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5
import org.kde.prison as Prison

PlasmoidItem {
    id: root
    property bool on: false
    property bool busy: false
    property string ssid: ""
    property string pass: ""
    property string error: ""
    readonly property string statusCmd: "/usr/local/bin/hotspot status"

    Plasmoid.icon: on ? "network-wireless-hotspot" : "network-wireless-disconnected"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    toolTipMainText: "Wi-Fi Hotspot"
    toolTipSubText: busy ? "Working…" : (on ? "On: " + ssid : "Off")
    switchWidth: Kirigami.Units.gridUnit * 10
    switchHeight: Kirigami.Units.gridUnit * 10

    function refresh() { runner.connectSource(statusCmd) }
    function set(state) {
        if (busy) return;
        busy = true; error = "";
        runner.connectSource("/usr/local/bin/hotspot " + (state ? "on" : "off") + " | cat");
    }

    P5.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source);
            const out = data["stdout"] || "";
            if (source === root.statusCmd) {
                root.on = out.startsWith("Hotspot is on");
                const n = out.match(/^Name: (.*)$/m), p = out.match(/^Password: (.*)$/m);
                root.ssid = n ? n[1] : ""; root.pass = p ? p[1] : "";
            } else {
                root.busy = false;
                if (!/Hotspot is (on|off)/.test(out)) root.error = /dismissed|authoriz/i.test(out) ? "Password prompt was cancelled." : out.trim();
                root.refresh();
            }
        }
    }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    fullRepresentation: PlasmaExtras.Representation {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 18
        Layout.preferredHeight: Kirigami.Units.gridUnit * 20
        contentItem: ColumnLayout {
            spacing: Kirigami.Units.largeSpacing
            PC.Switch {
                Layout.alignment: Qt.AlignHCenter
                text: root.busy ? "Working…" : (root.on ? "Hotspot is on" : "Hotspot is off")
                enabled: !root.busy
                checked: root.on
                onToggled: { root.set(checked); checked = Qt.binding(() => root.on) }
            }
            PC.Label { Layout.fillWidth: true; visible: root.error !== ""; text: root.error; textFormat: Text.PlainText; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter }
            Rectangle {
                visible: root.on
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                Layout.preferredHeight: Layout.preferredWidth
                color: "white"
                Prison.Barcode { anchors.fill: parent; anchors.margins: 8; barcodeType: Prison.Barcode.QRCode; content: root.on ? "WIFI:T:WPA;S:" + root.ssid + ";P:" + root.pass + ";;" : "" }
            }
            PC.Label { visible: root.on; Layout.alignment: Qt.AlignHCenter; text: root.ssid; textFormat: Text.PlainText; font.bold: true }
            PC.Label { visible: root.on; Layout.alignment: Qt.AlignHCenter; text: root.pass; textFormat: Text.PlainText }
            Item { Layout.fillHeight: true }
        }
    }
}
