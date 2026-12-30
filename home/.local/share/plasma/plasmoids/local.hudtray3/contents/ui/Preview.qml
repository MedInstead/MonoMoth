import QtQuick
import QtQml.Models
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC
import org.kde.pipewire as PipeWire
import org.kde.taskmanager as TaskManager
import org.kde.plasma.private.mpris as Mpris
// One card per window, as wide as its picture. Click: go there, middle click: close, right click: menu, like KDE's own.
Item {
    id: all
    readonly property var tip: parent // the taskbar's popup: knows the app, its windows and its player
    readonly property var task: tip ? tip.parentTask : null
    readonly property var bar: task ? task.tasksRoot : null
    readonly property var tasks: bar ? bar.tasksModel : null
    readonly property var player: tip ? tip.playerData : null
    readonly property bool group: tip ? tip.isGroup : false
    readonly property int most: Math.max(300, Screen.width - 40)
    implicitWidth: Math.min(most, row.width); implicitHeight: row.height
    TaskManager.VirtualDesktopInfo { id: desks }
    // which window gets the player and volume buttons: the one that names the track, otherwise the first
    readonly property int speaker: {
        if (!group || !player || !player.track || !tasks) return 0;
        for (let i = 0; i < tip.windows.length; ++i) if (String(tasks.data(tasks.makeModelIndex(tip.rootIndex.row, i), Qt.DisplayRole)).includes(player.track)) return i;
        return 0;
    }
    Flickable {
        anchors.fill: parent; contentWidth: row.width; contentHeight: row.height; interactive: row.width > width; clip: interactive; boundsBehavior: Flickable.StopAtBounds
        RowLayout {
            id: row
            spacing: 6
            Repeater { model: all.group || !all.tip ? 0 : 1; Card { at: all.tip.rootIndex; nr: 0; title: all.tip.display; small: all.tip.isMinimized; mapped: all.tip.isReadyForPainting; places: all.tip.virtualDesktops; everywhere: all.tip.isOnAllVirtualDesktops; geo: all.tasks ? all.tasks.data(at, TaskManager.AbstractTasksModel.Geometry) : null } }
            Repeater {
                model: DelegateModel {
                    model: all.group ? all.tasks : null
                    rootIndex: all.tip ? all.tip.rootIndex : undefined
                    delegate: Card {
                        required property var model
                        required property int index
                        nr: index; at: all.tasks.makeModelIndex(all.tip.rootIndex.row, index); title: model.display || ""; small: model.IsMinimized === true; mapped: model.IsMapped !== false
                        places: model.VirtualDesktops || []; everywhere: model.IsOnAllVirtualDesktops === true; geo: model.Geometry; now: model.IsActive === true
                    }
                }
            }
        }
    }
    component Tool: PC.ToolButton { implicitWidth: 24; implicitHeight: 24; icon.width: 16; icon.height: 16; display: PC.AbstractButton.IconOnly }
    component Line: PC.Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1 }
    component Card: Item {
        id: card
        property var at
        property int nr: 0
        property string title: ""
        property bool small: false
        property bool mapped: true
        property var places: []
        property bool everywhere: false
        property var geo: null
        property bool now: false
        readonly property var win: all.tip && all.tip.windows ? all.tip.windows[nr] : undefined
        readonly property string name: { const t = title.replace(/\s+[—–-]\s+[^—–-]*$/, ""); return t || title || (all.tip ? all.tip.appName : "") } // without the app's name at the end
        readonly property bool sounds: nr === all.speaker && !!all.task && all.task.tooltipControlsEnabled
        readonly property bool plays: sounds && !!all.player
        readonly property bool hears: sounds && all.task.hasAudioStream
        // the picture keeps the window's shape
        readonly property size shape: shot.item && shot.item.ready && shot.item.streamSize.width > 0 ? shot.item.streamSize : geo && geo.width > 0 ? Qt.size(geo.width, geo.height) : Qt.size(16, 9)
        readonly property real fit: Math.min(200 / shape.width, 124 / shape.height)
        readonly property bool pictured: !small && mapped
        // a player without a picture of its window shows its cover, large and in the cover's own shape
        readonly property url cover: plays && !pictured && all.player.artUrl ? all.player.artUrl : ""
        readonly property bool covered: String(cover) !== "" && art.status !== Image.Error
        readonly property real artFit: art.implicitWidth > 0 && art.implicitHeight > 0 ? Math.min(200 / art.implicitWidth, 152 / art.implicitHeight) : 0
        readonly property int picW: pictured ? Math.round(shape.width * fit) : !covered ? 132 : artFit ? Math.round(art.implicitWidth * artFit) : 152
        readonly property int picH: pictured ? Math.round(shape.height * fit) : !covered ? 56 : artFit ? Math.round(art.implicitHeight * artFit) : 152
        readonly property string track: plays && all.player.track && !title.includes(all.player.track) ? all.player.track : ""
        implicitWidth: Math.max(132, picW) + 8; implicitHeight: 32 + picH + (track ? 4 + names.height : 0) + (plays ? 32 : 0) + (hears ? 26 : 0)
        Layout.fillHeight: true // all as tall as the tallest, so there is no dead corner
        Rectangle { anchors.fill: parent; radius: 6; color: Kirigami.Theme.textColor; opacity: mouse.containsPress ? 0.2 : mouse.containsMouse || close.hovered ? 0.12 : card.now ? 0.07 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
        MouseArea {
            id: mouse
            anchors.fill: parent; hoverEnabled: true; enabled: card.win !== undefined; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onClicked: e => {
                if (e.button === Qt.RightButton) { all.bar.createContextMenu(all.task, card.at).show(); return }
                all.bar.cancelHighlightWindows();
                if (e.button === Qt.MiddleButton) all.tasks.requestClose(card.at); else { all.tasks.requestActivate(card.at); all.task.hideImmediately() }
            }
            onContainsMouseChanged: if (all.bar) all.bar.windowsHovered([String(card.win)], containsMouse)
        }
        Column {
            id: col
            x: 4; y: 4; width: parent.width - 8; spacing: 4
            Item {
                width: parent.width; height: 20
                Kirigami.Icon { id: icon; width: 16; height: 16; anchors.verticalCenter: parent.verticalCenter; source: all.tip ? all.tip.icon : "" }
                PC.Label { anchors { left: icon.right; leftMargin: 6; right: close.left; rightMargin: 2; verticalCenter: parent.verticalCenter } text: card.name; elide: Text.ElideRight; textFormat: Text.PlainText; font.pixelSize: 12; font.bold: card.now; maximumLineCount: 1 }
                Tool { id: close; anchors { right: parent.right; verticalCenter: parent.verticalCenter } implicitWidth: 20; implicitHeight: 20; icon.name: "window-close"; icon.width: 12; icon.height: 12; opacity: hovered || mouse.containsMouse ? 1 : 0.45; Accessible.name: "Close window"; onClicked: { all.bar.cancelHighlightWindows(); all.tasks.requestClose(card.at) } }
            }
            Item {
                width: card.picW; height: card.pictured ? card.picH : Math.max(card.picH, card.height - card.implicitHeight + card.picH); anchors.horizontalCenter: parent.horizontalCenter
                Kirigami.Icon { visible: !(shot.item && shot.item.ready) && art.status !== Image.Ready; anchors.centerIn: parent; width: 40; height: 40; source: all.tip ? all.tip.icon : ""; opacity: card.small ? 0.55 : 0.9 }
                Image { id: art; anchors.fill: parent; visible: card.covered && status === Image.Ready; source: card.cover; fillMode: Image.PreserveAspectFit; asynchronous: true; retainWhileLoading: true; sourceSize: Qt.size(400, 400) }
                Loader {
                    id: shot
                    anchors.fill: parent; asynchronous: true; active: card.pictured && card.win !== undefined
                    sourceComponent: PipeWire.PipeWireSourceItem { nodeId: cast.nodeId; TaskManager.ScreencastingRequest { id: cast; uuid: card.win } }
                }
                Rectangle { anchors.fill: parent; visible: card.pictured || art.visible; color: "transparent"; radius: 2; border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, 0.18) } }
                Rectangle { // on another desktop: its number
                    readonly property var d: card.places && card.places.length ? card.places[0] : null
                    visible: !card.everywhere && d !== null && desks.numberOfDesktops > 1 && !Array.from(card.places).includes(desks.currentDesktop)
                    x: 4; y: parent.height - height - 4; width: 18; height: 18; radius: 4; color: Kirigami.Theme.backgroundColor; opacity: 0.9
                    PC.Label { anchors.centerIn: parent; font.pixelSize: 11; text: desks.desktopIds.indexOf(parent.d) + 1 }
                }
            }
            Column {
                id: names
                visible: card.track !== ""; width: parent.width
                Line { text: card.track; font { pixelSize: 12; bold: true } }
                Line { visible: text !== ""; text: card.plays ? all.player.artist || "" : ""; font.pixelSize: 11; opacity: 0.7 }
            }
            Row {
                visible: card.plays; height: 28; spacing: 6; anchors.horizontalCenter: parent.horizontalCenter
                Tool { anchors.verticalCenter: parent.verticalCenter; enabled: card.plays && all.player.canGoPrevious; icon.name: "media-skip-backward"; onClicked: all.player.Previous() }
                Tool { readonly property bool on: card.plays && all.player.playbackStatus === Mpris.PlaybackStatus.Playing; implicitWidth: 28; implicitHeight: 28; icon { width: 22; height: 22 } enabled: card.plays && (on ? all.player.canPause : all.player.canPlay); icon.name: on ? "media-playback-pause" : "media-playback-start"; onClicked: on ? all.player.Pause() : all.player.Play() }
                Tool { anchors.verticalCenter: parent.verticalCenter; enabled: card.plays && all.player.canGoNext; icon.name: "media-skip-forward"; onClicked: all.player.Next() }
            }
            Row {
                visible: card.hears; width: parent.width; height: 22
                Tool { id: mute; implicitHeight: 22; icon.name: card.hears && all.task.muted ? "audio-volume-muted" : "audio-volume-high"; onClicked: all.task.toggleMuted() }
                PC.Slider {
                    visible: card.hears; width: parent.width - mute.width; height: 22
                    readonly property var streams: card.hears ? all.task.audioStreams : []
                    readonly property real loudest: streams.reduce((m, s) => Math.max(m, s.volume), 0)
                    from: 0; to: 65536; stepSize: 655; value: loudest; opacity: card.hears && all.task.muted ? 0.5 : 1; Accessible.name: "Volume"
                    onMoved: { const top = loudest; for (const s of streams) { const v = value > 0 && top > 0 ? Math.min(Math.round(s.volume / top * value), to) : value; s.model.Volume = v; s.model.Muted = v === 0 } }
                }
            }
        }
    }
}
