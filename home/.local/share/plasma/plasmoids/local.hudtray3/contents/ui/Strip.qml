import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.networkmanagement as NM
import org.kde.plasma.private.battery
import org.kde.plasma.private.brightnesscontrolplugin as Br
import org.kde.plasma.private.volume as Vol
import org.kde.bluezqt as Bt

Item {
    id: strip
    readonly property int slot: 34
    property Item host: root
    property alias button: moth
    implicitWidth: moth.width + area.width + 8

    // a removed widget lives on for a while so it can be undone; the tray must not wait for that
    Tray { id: tray; host: strip; on: !Plasmoid.destroyed && strip.Window.window !== null }

    Raise { id: raise }

    // ---- readings
    QtObject {
        id: live
        readonly property var sink: Vol.PreferredDevice.sink
        readonly property real vol: sink ? sink.volume / Vol.PulseAudio.NormalVolume : 0
        readonly property bool muted: !sink || sink.muted
        property real light: -1
        readonly property real charge: bat.percent / 100
        readonly property bool plugged: bat.pluggedIn
        readonly property string netIcon: String(net.connectionIcon)
        readonly property int wifi: { const m = netIcon.match(/(?:wireless|mobile)[a-z-]*-(\d+)/); return m ? Number(m[1]) : -1 }
        readonly property bool wired: /wired/.test(netIcon) && !/disconnect|unavail/.test(netIcon)
        readonly property bool bt: Bt.Manager.bluetoothOperational
        readonly property int btCount: Bt.Manager.connectedDevices ? Bt.Manager.connectedDevices.length : 0
    }
    BatteryControlModel { id: bat }
    NM.ConnectionIcon { id: net }
    Br.ScreenBrightnessControl { id: lux; isSilent: true }
    Instantiator {
        model: lux.displays
        delegate: QtObject { required property int index; required property int brightness; required property int maxBrightness; readonly property real part: brightness / Math.max(1, maxBrightness)
            onPartChanged: if (index === 0) live.light = part
            Component.onCompleted: if (index === 0) live.light = part }
    }

    // ---- items, and which side they are on
    property var entries: ({})
    ListModel { id: bar }
    property ListModel extras: ListModel { }
    readonly property var pinned: Plasmoid.configuration.pinned
    onPinnedChanged: later.restart()
    Timer { id: later; interval: 30; onTriggered: strip.sync() }
    Repeater {
        id: all
        model: tray.grid ? tray.grid.model : null
        Entry { now: live; link: tray; raiser: raise; onPresentChanged: later.restart(); onKeyChanged: later.restart() }
        onItemAdded: later.restart()
        onItemRemoved: later.restart()
    }
    function fill(list, keys) { // change only what differs, so the rest can glide
        for (let i = list.count - 1; i >= 0; i--) if (!keys.includes(list.get(i).itemKey)) list.remove(i);
        keys.forEach((k, i) => {
            let at = -1;
            for (let j = i; j < list.count; j++) if (list.get(j).itemKey === k) { at = j; break }
            if (at < 0) list.insert(i, { itemKey: k }); else if (at !== i) list.move(at, i, 1);
        });
    }
    function sync() {
        if (dragged !== "") return;                     // letGo() comes back here
        const e = {}, order = [];
        for (let i = 0; i < all.count; i++) { const x = all.itemAt(i); if (!x || !x.present) continue; let k = x.key; for (let n = 2; e[k]; n++) k = x.key + "#" + n; e[k] = x; order.push(k) }
        entries = e;
        fill(bar, pinned.filter(k => e[k]));
        fill(extras, order.filter(k => !pinned.includes(k)));
    }

    // from the drawer: it closes first, otherwise the two windows take the focus from each other
    property string next: ""
    function openLater(key) { next = key; drawer.visible = false; opener.restart() }
    Timer { id: opener; interval: 160; onTriggered: { const e = strip.entries[strip.next]; if (e) e.activate(moth) } }

    // ---- dragging
    property bool wasOpen: false
    property string dragged: ""
    property int gap: -1                                // where a dropped icon would land on the bar
    property var wish: null
    function lift(key) { dragged = key; wish = null; wasOpen = drawer.visible; drawer.visible = true }
    function letGo() { // after the system drag has ended, so nothing it uses disappears under it
        const key = dragged, w = wish;
        wish = null; gap = -1;
        Qt.callLater(() => {
            dragged = "";
            if (w) {
                const list = pinned.filter(k => k !== key);
                if (w.to === "bar") {
                    // the slot counts only icons that are showing; find the same spot in the full list
                    const shown = [];
                    for (let i = 0; i < bar.count; i++) if (bar.get(i).itemKey !== key) shown.push(bar.get(i).itemKey);
                    const next = shown[w.at];
                    list.splice(next ? list.indexOf(next) : list.length, 0, key);
                }
                Plasmoid.configuration.pinned = list;
            }
            if (!wasOpen && !(w && w.to === "drawer")) drawer.visible = false;
            sync();
        });
    }

    PlasmaCore.ToolTipArea {
        id: moth
        anchors.verticalCenter: parent.verticalCenter
        x: 4; width: 32; height: 32
        mainText: drawer.visible ? "" : "More icons"
        subText: drawer.visible ? "" : "Drag them onto the bar to pin them"
        property bool was: false
        readonly property bool call: { for (let i = 0; i < strip.extras.count; i++) { const x = strip.entries[strip.extras.get(i).itemKey]; if (x && x.alert) return true } return false }
        Rectangle { anchors.centerIn: parent; width: 30; height: 30; radius: 5; color: "#f2f2f2"; opacity: mm.containsMouse || drawer.visible ? 0.12 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
        Moth { anchors.centerIn: parent; open: drawer.visible ? 1 : 0; hover: mm.containsMouse; opacity: mm.containsMouse || drawer.visible ? 1 : 0.8 }
        Rectangle { visible: moth.call; x: 23; y: 4; width: 5; height: 5; radius: 2.5; color: "#ff4a4a" }
        MouseArea {
            id: mm
            anchors.fill: parent
            hoverEnabled: true
            onPressed: { moth.hideImmediately(); moth.was = drawer.visible }
            onClicked: { if (tray.state_) tray.state_.expanded = false; drawer.visible = !moth.was }
        }
    }
    Drawer { id: drawer; owner: strip; visualParent: moth; visible: false }

    Item {
        id: area
        anchors { left: moth.right; top: parent.top; bottom: parent.bottom }
        readonly property bool fromBar: { for (let i = 0; i < bar.count; i++) if (bar.get(i).itemKey === strip.dragged) return true; return false }
        width: Math.max(1, bar.count + (strip.dragged !== "" && !fromBar ? 1 : 0)) * strip.slot
        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Rectangle { // the slot it would drop into
            visible: strip.gap >= 0
            x: strip.gap * strip.slot + 2; anchors.verticalCenter: parent.verticalCenter
            width: 30; height: 30; radius: 5; color: "transparent"; border { width: 1; color: "#90f2f2f2" }
            Behavior on x { NumberAnimation { duration: 120 } }
        }
        Repeater {
            model: bar
            Cell {
                id: pin
                required property int index
                required property string itemKey
                key: itemKey
                owner: strip
                entry: strip.entries[itemKey] ?? null
                anchors.verticalCenter: parent.verticalCenter
                readonly property int seat: { // make room while something is being carried
                    if (strip.dragged === "" || lifted) return index;
                    let n = 0;
                    for (let i = 0; i < index; i++) if (bar.get(i).itemKey !== strip.dragged) n++;
                    return strip.gap >= 0 && n >= strip.gap ? n + 1 : n;
                }
                x: seat * strip.slot + 1
                visible: !lifted
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                NumberAnimation on scale { from: 0.4; to: 1; duration: 260; easing.type: Easing.OutBack }
            }
        }
        DropArea {
            anchors.fill: parent
            keys: ["application/x-moth-tray"]
            function at(x) { return Math.max(0, Math.min(bar.count - (area.fromBar ? 1 : 0), Math.floor(x / strip.slot))) }
            onPositionChanged: event => strip.gap = at(event.x)
            onEntered: event => strip.gap = at(event.x)
            onExited: strip.gap = -1
            onDropped: event => { strip.wish = { to: "bar", at: at(event.x) }; event.accept(Qt.MoveAction) }
        }
    }
}
