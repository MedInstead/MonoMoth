import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
Item {
    id: panel
    required property var hud
    property int tab: 0
    property bool unfoldAnim: true
    readonly property bool hovered: hh.hovered
    HoverHandler { id: hh }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: e => ctx.popup(e.x, e.y) } // below everything else
    CtxMenu { id: ctx; objectName: "ctx"; hud: panel.hud }
    readonly property var tabs: [["HOME", "go-home-symbolic"], ["CLIPBOARD", "edit-paste-symbolic"], ["NOTIFICATIONS", "notifications"], ["SYSTEM", "utilities-system-monitor"], ["TOOLS", "chronometer"], ["CALENDAR", "view-calendar"]]
    implicitWidth: 860; implicitHeight: 440
    ColumnLayout {
        id: body
        anchors { fill: parent; margins: 14 }
        spacing: 12
        transformOrigin: Item.Top
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6
            Repeater { model: panel.tabs; Btn { required property int index; required property var modelData; icon: modelData[1]; iconSize: 14; text: modelData[0]; implicitHeight: 28; on: panel.tab === index; onClicked: panel.tab = index } }
        }
        Loader {
            id: page
            Layout.fillWidth: true; Layout.fillHeight: true
            sourceComponent: [home, clip, notif, sys, tools, cal][panel.tab]
            onLoaded: fade.restart()
            NumberAnimation { id: fade; target: page; property: "opacity"; from: 0; to: 1; duration: 160 }
        }
    }
    Component { id: home; Home { hud: panel.hud } }
    Component { id: clip; Clip { hud: panel.hud } }
    Component { id: notif; Notif { hud: panel.hud } }
    Component { id: sys; Sys { hud: panel.hud } }
    Component { id: tools; Tools { hud: panel.hud } }
    Component { id: cal; Cal { hud: panel.hud } }
    focus: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) { if (ctx.shown) ctx.shown = false; else hud.closeRequested(); e.accepted = true }
        else if (e.key === Qt.Key_Tab && (e.modifiers & Qt.ControlModifier)) { tab = (tab + 1) % tabs.length; e.accepted = true }
    }
    // Unfold from the top centre, under the pill
    ParallelAnimation {
        id: unfold
        NumberAnimation { target: body; property: "scale"; from: 0.86; to: 1; duration: 240; easing.type: Easing.OutCubic }
        NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: 200 }
    }
    Connections { target: panel.hud; function onOpenChanged() { ctx.shown = false; if (panel.hud.open) { if (panel.unfoldAnim) unfold.restart(); panel.forceActiveFocus() } } }
}
