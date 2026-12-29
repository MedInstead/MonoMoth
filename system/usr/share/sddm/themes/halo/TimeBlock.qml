import QtQuick
Column {
    id: t
    property real k: 1
    property date now: new Date()
    readonly property var en: Qt.locale("en_US")
    spacing: -6 * k
    Row {
        spacing: 14 * t.k
        HT { id: big; px: 148 * t.k; font.weight: Font.ExtraLight; font.letterSpacing: -6 * t.k; text: t.now.toLocaleTimeString(t.en, "hh:mm AP").slice(0, 5) }
        HT { px: 22 * t.k; opacity: 0.7; anchors.baseline: big.baseline; text: t.now.toLocaleTimeString(t.en, "AP") }
    }
    HT { px: 19 * t.k; opacity: 0.85; font.letterSpacing: 5 * t.k; text: t.now.toLocaleDateString(t.en, "dddd / d MMMM yyyy").toUpperCase() }
}
