import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
ColumnLayout {
    id: page
    required property var hud
    signal clearAll()
    signal dismiss(int row)
    spacing: 8
    Head {
        Layout.fillWidth: true; text: "NOTIFICATIONS"; note: list.count + " LOGGED"
        Btn { implicitHeight: 24; text: page.hud.dnd ? "Quiet: on" : "Quiet: off"; on: page.hud.dnd; onClicked: page.hud.dndToggled() }
        Btn { implicitHeight: 24; text: "Clear"; enabled: list.count > 0; onClicked: page.hud.notifClear() }
    }
    ListView {
        id: list
        Layout.fillWidth: true; Layout.fillHeight: true
        clip: true; spacing: 5
        model: page.hud.notifModel
        delegate: Rectangle {
            id: row
            required property int index
            required property var model
            function plain(s) { return String(s || "").replace(/<br\s*\/?>/gi, " ").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").replace(/\s+/g, " ").trim() }
            width: ListView.view.width; height: 50; radius: 3; color: "#10f2f2f2"
            Kirigami.Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; source: row.model.applicationIconName || row.model.iconName || "notifications" }
            Column {
                x: 46; width: parent.width - 90; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                T { width: parent.width; px: 12; strong: true; text: row.plain(row.model.summary) || row.model.applicationName || "" }
                T { width: parent.width; px: 11; dim: 0.65; text: (row.model.created ? Qt.formatTime(row.model.created, "h:mm AP") + "  " : "") + (row.model.applicationName || "") + (row.model.body ? " / " + row.plain(row.model.body) : "") }
            }
            Btn { anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 6 } implicitWidth: 26; implicitHeight: 26; icon: "window-close-symbolic"; iconSize: 12; onClicked: page.hud.notifClose(row.index) }
        }
        T { anchors.centerIn: parent; visible: list.count === 0; text: "NO_NEW_TRANSMISSIONS"; dim: 0.4 }
    }
}
