import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.notificationmanager as NM
import org.kde.plasma.private.clipboard as Klip
// The closed island is the widget itself. It opens either a popup (pill mode) or a surface
// that grows out of the top edge (attached mode); Plasma's own popup handling is not used.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    activationTogglesExpanded: false
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: hudData.open ? "" : (hudData.track || "HUD Island")
    toolTipSubText: hudData.open ? "" : "Click to open. Middle-click: play/pause. Scroll: volume."

    readonly property bool attached: Plasmoid.configuration.attached
    readonly property bool hoverOpen: Plasmoid.configuration.hoverOpen
    property Item pillItem: null
    property double closedAt: 0

    function open(byHover) {
        if (!pillItem || hudData.open) return;
        openedByHover = byHover;
        if (attached) overlay.expand(pillItem.sceneRect(), byHover);
        else { popup.visible = true; if (!byHover) popup.requestActivate() }
        nlist.lastRead = new Date();
    }
    // Closed on purpose: ignore hover until the pointer has really been away from the island
    property bool hoverHeld: false
    function close() { if (hudData.open) { hoverHeld = true; release.restart() } popup.visible = false; overlay.collapse() }
    Timer { id: release; interval: 600; onTriggered: if (!root.overPill) root.hoverHeld = false }
    function toggle() {
        if (hudData.open) close();
        else if (Date.now() - closedAt > 250) open(false); // the same click may just have closed it
    }
    onAttachedChanged: close()
    Connections { target: Plasmoid; function onActivated() { root.toggle() } }
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "Attach to Top Edge"; checkable: true; checked: Plasmoid.configuration.attached; onTriggered: Plasmoid.configuration.attached = !Plasmoid.configuration.attached },
        PlasmaCore.Action { text: "Open on Hover"; checkable: true; checked: Plasmoid.configuration.hoverOpen; onTriggered: Plasmoid.configuration.hoverOpen = !Plasmoid.configuration.hoverOpen }
    ]

    NM.Settings { id: nset }
    NM.Notifications { id: nlist; showExpired: true; showDismissed: true; showJobs: false; sortMode: NM.Notifications.SortByDate; sortOrder: Qt.DescendingOrder; groupMode: NM.Notifications.GroupDisabled; limit: 50 }
    Klip.HistoryModel { id: hist }
    Hud {
        id: hudData
        open: popup.visible || overlay.shown
        clipModel: hist
        notifModel: nlist
        notes: Plasmoid.configuration.notes
        attached: root.attached
        hoverOpen: root.hoverOpen
        blur: Plasmoid.configuration.blur
        toasts: Plasmoid.configuration.toasts
        openDelay: Plasmoid.configuration.openDelay
        closeDelay: Plasmoid.configuration.closeDelay
        transparency: root.attached ? Plasmoid.configuration.notchTransparency : Plasmoid.configuration.popupTransparency
        onOptionSet: (name, value) => { Plasmoid.configuration[name === "transparency" ? (root.attached ? "notchTransparency" : "popupTransparency") : name] = value }
        onOptionToggled: name => { Plasmoid.configuration[name] = !Plasmoid.configuration[name] }
        appList: Plasmoid.configuration.apps
        onNotesChanged: if (Plasmoid.configuration.notes !== notes) Plasmoid.configuration.notes = notes
        dnd: { const d = nset.notificationsInhibitedUntil; return !!d && !isNaN(d) && d.getTime() > now.getTime() }
        onDndToggled: {
            if (dnd) nset.notificationsInhibitedUntil = undefined;
            else { const d = new Date(); d.setFullYear(d.getFullYear() + 1); nset.notificationsInhibitedUntil = d }
            nset.save();
        }
        onCloseRequested: root.close()
        function notifClear() { nlist.clear(NM.Notifications.ClearExpired) }
        function notifClose(row) { nlist.close(nlist.index(row, 0)) }
    }
    Connections { target: hudData; function onOpenChanged() { if (!hudData.open) { root.openedByHover = false; root.closedAt = Date.now() } } }

    Overlay { id: overlay; hud: hudData; unread: nlist.unreadNotificationsCount; onDismissed: root.close() }
    // Notifications. Plasma's applet must be loaded first; until then, or if this fails, its own popups are used.
    property bool stockReady: false
    Loader { id: source; active: root.stockReady && Plasmoid.configuration.toasts; source: "NotifSource.qml"; onStatusChanged: if (status === Loader.Error) console.warn("HUD Island: notifications left to Plasma") }
    Timer {
        // asked through the helper, because a failed import would be remembered by the QML engine
        property int waited: 0
        interval: 500; repeat: true; triggeredOnStart: true; running: !root.stockReady && Plasmoid.configuration.toasts
        onTriggered: {
            if (helper.item) root.stockReady = helper.item.resourceExists(":/qt/qml/plasma/applet/org/kde/plasma/notifications/qmldir");
            else if (++waited > 20) root.stockReady = true;
        }
    }
    Loader { id: helper; source: "Blur.qml" }
    Toasts {
        id: toasts
        hud: hudData; svc: source.item; unread: nlist.unreadNotificationsCount
        rectOf: () => root.pillItem ? root.pillItem.sceneRect() : Qt.rect(900, 2, 130, 28)
        floating: !root.attached || hudData.open || overlay.visible
        floatY: hudData.open ? 492 : 40
    }
    PlasmaCore.Dialog {
        id: popup
        visible: false
        visualParent: root.pillItem
        location: Plasmoid.location
        type: PlasmaCore.Dialog.AppletPopup
        hideOnWindowDeactivate: true
        backgroundHints: hudData.transparency > 50 ? PlasmaCore.Dialog.NoBackground : PlasmaCore.Dialog.StandardBackground
        mainItem: Panel {
            id: popupPanel
            hud: hudData; width: implicitWidth; height: implicitHeight
            Rectangle {
                z: -1
                parent: popupPanel.parent
                anchors.fill: parent
                radius: 5
                color: Qt.rgba(11 / 255, 11 / 255, 13 / 255, hudData.transparency > 50 ? 1 - hudData.transparency / 100 : 1 - hudData.transparency / 50)
            }
        }
    }

    Loader { // above 50% the popup draws its own background, so it needs its own blur
        source: "Blur.qml"
        onLoaded: {
            item.window = popup; item.notch = false; item.radius = 5;
            item.active = Qt.binding(() => hudData.blur && hudData.transparency > 50);
            item.width = Qt.binding(() => popup.width); item.height = Qt.binding(() => popup.height);
        }
    }

    // Open on hover: short delay in, longer delay out, and never close while typing
    property bool openedByHover: false
    readonly property bool overPill: pillItem ? pillItem.hovered : false
    readonly property bool overAny: overPill || overlay.hovered || popupPanel.hovered
    onOverPillChanged: { if (!overPill && !release.running && !overlay.visible) hoverHeld = false; if (hoverOpen && overPill && !hoverHeld && !hudData.open) enter.restart(); else enter.stop() }
    onOverAnyChanged: { if (overAny) leave.stop(); else if (openedByHover && hudData.open) leave.restart() }
    Timer { id: enter; interval: hudData.openDelay; onTriggered: root.open(true) }
    Timer {
        id: leave
        interval: Math.max(50, hudData.closeDelay)
        onTriggered: {
            if (root.overAny || !hudData.open) return;
            const i = popup.visible && popup.active ? popup.activeFocusItem : null;
            if (overlay.typing || (i && i.cursorPosition !== undefined)) restart(); else { root.close(); root.hoverHeld = false } // left by itself: hover may reopen at once
        }
    }

    fullRepresentation: Pill {
        id: pillRep
        hud: hudData
        attached: root.attached
        covered: overlay.visible || (toasts.visible && !toasts.floating)
        unread: nlist.unreadNotificationsCount
        Component.onCompleted: root.pillItem = pillRep
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.maximumWidth: implicitWidth
        onPressed: { enter.stop(); root.toggle() }
    }
}
