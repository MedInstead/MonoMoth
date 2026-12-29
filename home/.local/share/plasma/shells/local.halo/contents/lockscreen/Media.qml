import QtQuick
import org.kde.plasma.private.mpris as Mpris
Item {
    id: m
    property real k: 1
    signal used()
    readonly property bool has: rep.count > 0
    width: 520 * k; height: 62 * k
    Repeater {
        id: rep
        model: Mpris.MultiplexerModel { }
        Column {
            id: c
            required property var model
            anchors.right: parent.right
            spacing: 8 * m.k
            HT { anchors.right: parent.right; width: Math.min(implicitWidth, m.width); elide: Text.ElideRight; px: 17 * m.k
                text: (c.model.track || "NO TITLE") + (c.model.artist ? "  /  " + c.model.artist : "") }
            Row {
                anchors.right: parent.right; spacing: 14 * m.k; enabled: c.model.canControl
                HBtn { px: 15 * m.k; label: "PREV"; enabled: c.model.canGoPrevious; onClicked: { m.used(); c.model.container.Previous() } }
                HBtn { px: 15 * m.k; label: c.model.playbackStatus === Mpris.PlaybackStatus.Playing ? "PAUSE" : "PLAY"; onClicked: { m.used(); c.model.container.PlayPause() } }
                HBtn { px: 15 * m.k; label: "NEXT"; enabled: c.model.canGoNext; onClicked: { m.used(); c.model.container.Next() } }
            }
        }
    }
}
