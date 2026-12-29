import QtQuick
Column {
    id: t
    property real k: 1
    property date now: new Date()
    readonly property var en: Qt.locale("en_US")
    spacing: 2 * k
    Row {
        spacing: 12 * t.k
        HT { id: big; px: 92 * t.k; font { family: "Michroma"; weight: Font.Normal } text: t.now.toLocaleTimeString(t.en, "hh:mm AP").slice(0, 5) }
        HT { px: 20 * t.k; font { family: "Michroma"; weight: Font.Normal } anchors.baseline: big.baseline; text: t.now.toLocaleTimeString(t.en, "AP") }
    }
    HT { px: 23 * t.k; font.weight: Font.DemiBold; text: t.now.toLocaleDateString(t.en, "dddd, d MMMM yyyy") }
}
