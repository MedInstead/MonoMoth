import QtQuick
import org.kde.plasma.private.battery
// Battery as a gel cell
Row {
    id: p
    property real k: 1
    readonly property bool has: bat.hasInternalBatteries
    spacing: 9 * k
    BatteryControlModel { id: bat }
    Look { id: look }
    Item {
        width: 40 * p.k; height: 18 * p.k; anchors.verticalCenter: parent.verticalCenter
        Rectangle { width: 36 * p.k; height: parent.height; radius: 5 * p.k; color: "#50000000"; border { width: 1; color: "#d0ffffff" }
            Gel { x: 2 * p.k; y: x; height: parent.height - 2 * y; width: Math.max(height * 0.6, (parent.width - 2 * x) * bat.percent / 100); radius: 3 * p.k
                readonly property bool low: bat.percent <= 15 && !bat.pluggedIn
                a: low ? "#ffb0b6" : look.pal.fill0; b: low ? "#f06070" : look.pal.fill1; c: low ? "#d02038" : look.pal.fill2; d: b } }
        Rectangle { x: 37 * p.k; anchors.verticalCenter: parent.verticalCenter; width: 3 * p.k; height: 8 * p.k; radius: 1; color: "#d0ffffff" }
    }
    HT { px: 16 * p.k; font.weight: Font.DemiBold; text: bat.percent + "%" + (bat.pluggedIn ? "  plugged in" : ""); anchors.verticalCenter: parent.verticalCenter }
}
