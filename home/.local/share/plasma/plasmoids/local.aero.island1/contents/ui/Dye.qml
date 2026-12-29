import QtQuick
import org.kde.kirigami as Kirigami
// Only items inside a window receive the live colors, so every widget keeps one of these and it feeds the shared palette.
Item {
    id: d
    width: 1; height: 1; opacity: 0 // a hidden item would miss color changes
    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    function feed() {
        const t = d.Kirigami.Theme
        if (!d.Window.window || t.textColor.a === 0 || Qt.colorEqual(t.textColor, t.backgroundColor)) return
        A.bg = t.backgroundColor; A.ink = t.textColor; A.muted = t.disabledTextColor; A.accent = t.activeTextColor
        A.sky = t.hoverColor; A.sel = t.highlightColor; A.bad = t.negativeTextColor; A.ok = t.positiveTextColor
    }
    readonly property string key: [Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, Kirigami.Theme.hoverColor, Kirigami.Theme.highlightColor, Kirigami.Theme.activeTextColor].join()
    onKeyChanged: Qt.callLater(feed)
    Window.onWindowChanged: Qt.callLater(feed)
    Component.onCompleted: Qt.callLater(feed)
}
