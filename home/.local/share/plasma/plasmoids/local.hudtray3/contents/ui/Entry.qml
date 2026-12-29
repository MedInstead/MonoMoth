import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
// One tray item: what to draw, and how to pass clicks on to the stock link. Not visible itself.
Item {
    id: e
    required property int index
    required property var model
    required property var now               // the readings
    required property var link
    required property var raiser
    Component.onCompleted: if (!applet) raiser.learn(model.DataEngineSource)
    function prepare() { if (!applet) raiser.before(model.DataEngineSource, [model.Id, model.Title, model.ToolTipTitle]) }
    visible: false
    readonly property string key: String(model.itemId ?? "")
    readonly property Item applet: model.applet ?? null
    readonly property bool present: key !== "" && model.status !== PlasmaCore.Types.HiddenStatus
    readonly property bool alert: model.status === PlasmaCore.Types.NeedsAttentionStatus
    readonly property bool open: link.state_ !== null && link.state_.expanded && applet !== null && link.state_.activeApplet === applet
    readonly property string title: (applet ? (applet.toolTipMainText || applet.Plasmoid.title) : (model.ToolTipTitle || model.Title || key)) || ""
    readonly property string sub: (applet ? applet.toolTipSubText : model.ToolTipSubTitle) || ""
    readonly property string name: (applet ? applet.Plasmoid.title : (model.Title || key)) || ""
    readonly property var face: {
        switch (key) {
        case "org.kde.plasma.volume": return { kind: "volume", level: now.vol, on: !now.muted, lit: !now.muted };
        case "org.kde.plasma.brightness": return { kind: "sun", level: Math.max(0, now.light) };
        case "org.kde.plasma.battery": return { kind: "battery", level: now.charge, extra: now.plugged, ink: now.charge <= 0.15 && !now.plugged ? "#ff4a4a" : "#f2f2f2" };
        case "org.kde.plasma.networkmanagement": return now.wired ? { kind: "lan" } : { kind: "wifi", level: Math.max(0, now.wifi) / 100, on: now.wifi >= 0, lit: now.wifi >= 0 };
        case "org.kde.plasma.bluetooth": return { kind: "bluetooth", lit: now.bt, extra: now.btCount > 0 };
        case "local.hotspot": return { kind: "hotspot", on: applet !== null && applet.on === true, lit: applet !== null && applet.on === true };
        case "org.kde.plasma.clipboard": return { kind: "clipboard" };
        case "org.kde.plasma.notifications": return { kind: "bell" };
        case "org.kde.kdeconnect": return { kind: "phone" };
        case "org.kde.plasma.mediacontroller": return { kind: "media" };
        case "org.kde.plasma.devicenotifier": return { kind: "usb" };
        case "org.kde.kscreen": return { kind: "screen" };
        case "org.kde.plasma.keyboardlayout": case "org.kde.plasma.keyboardindicator": case "org.kde.plasma.manage-inputmethod": return { kind: "keyboard" };
        case "org.kde.plasma.cameraindicator": return { kind: "camera" };
        case "org.kde.plasma.weather": return { kind: "cloud" };
        case "Cachy-Update": return { kind: "box", extra: /available/.test(String(model.IconName)) };
        }
        return applet ? { fallback: applet.Plasmoid.icon } : { fallback: model.Icon || model.IconName || null };
    }
    function press(mouse, cell) { link.anchor = cell; const s = link.item(index, cell); if (s) s.pressed(mouse) }
    function click(mouse, cell) {
        const s = link.item(index, cell);
        if (!s) return;
        if (applet) { s.clicked(mouse); return }
        if (mouse.button === Qt.LeftButton && !model.ItemIsMenu) { prepare(); raiser.after() }
        s.clicked({ button: mouse.button, x: s.width / 2, y: s.height / 2 });   // apps place their menu by this
    }
    function activate(cell) { link.anchor = cell; const s = link.item(index, cell); if (!s) return; if (!applet && !model.ItemIsMenu) { prepare(); raiser.after() } s.activated(Qt.point(s.width / 2, s.height / 2)) }
    function roll(wheel) { const s = link.item(index, null); if (s) s.wheel(wheel) }
}
