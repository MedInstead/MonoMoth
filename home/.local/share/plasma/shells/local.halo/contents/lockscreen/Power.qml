import QtQuick
import org.kde.plasma.private.battery
// Battery as a row of ticks
Row {
    id: p
    property real k: 1
    readonly property bool has: bat.hasInternalBatteries
    spacing: 14 * k
    layoutDirection: Qt.RightToLeft
    BatteryControlModel { id: bat }
    HT { px: 14 * p.k; text: bat.percent + "%" + (bat.pluggedIn ? " +" : ""); anchors.verticalCenter: parent.verticalCenter }
    Row {
        spacing: 4 * p.k; anchors.verticalCenter: parent.verticalCenter
        Repeater { model: 20; Rectangle { required property int index; width: Math.max(1, 2 * p.k); height: 12 * p.k; color: bat.percent <= 15 && !bat.pluggedIn ? "#ff4a4a" : "#f2f2f2"; opacity: index < bat.percent / 5 ? 0.95 : 0.22 } }
    }
    HT { px: 12 * p.k; opacity: 0.6; font.letterSpacing: 3 * p.k; text: "PWR"; anchors.verticalCenter: parent.verticalCenter }
}
