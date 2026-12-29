import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
RowLayout {
    id: page
    required property var hud
    readonly property var st: hud.st
    spacing: 18
    ColumnLayout {
        Layout.preferredWidth: 330; Layout.maximumWidth: 330; Layout.fillHeight: true
        spacing: 9
        Head { Layout.fillWidth: true; text: "MEDIA"; note: page.hud.player ? page.hud.player.identity : "" }
        RowLayout {
            Layout.fillHeight: false; Layout.preferredHeight: 104; Layout.maximumHeight: 104
            spacing: 12
            Rectangle {
                Layout.preferredWidth: 104; Layout.preferredHeight: 104
                color: A.wash(0.13); radius: 14; clip: true
                Kirigami.Icon { anchors.centerIn: parent; width: 36; height: 36; source: "folder-music-symbolic"; isMask: true; color: A.ink; opacity: 0.35; visible: art.status !== Image.Ready }
                Image { id: art; anchors.fill: parent; source: page.hud.player ? (page.hud.player.artUrl || "") : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(208, 208) }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                T { Layout.fillWidth: true; text: page.hud.track || "No signal"; px: 15; strong: true; wrapMode: Text.Wrap; maximumLineCount: 2 }
                T { Layout.fillWidth: true; text: page.hud.artist || (page.hud.player ? "" : "Nothing is playing"); px: 12; dim: 0.65 }
                Item { Layout.fillHeight: true }
                Row {
                    spacing: 5
                    Btn { icon: "media-playlist-shuffle"; on: page.hud.shuffle; enabled: !!page.hud.player; iconSize: 14; onClicked: page.hud.toggleShuffle() }
                    Btn { icon: "media-skip-backward"; enabled: !!page.hud.player && page.hud.player.canGoPrevious; iconSize: 16; onClicked: page.hud.player.Previous() }
                    Btn { icon: page.hud.playing ? "media-playback-pause" : "media-playback-start"; enabled: !!page.hud.player; iconSize: 18; onClicked: page.hud.player.PlayPause() }
                    Btn { icon: "media-skip-forward"; enabled: !!page.hud.player && page.hud.player.canGoNext; iconSize: 16; onClicked: page.hud.player.Next() }
                }
            }
        }
        RowLayout {
            readonly property real len: page.hud.player ? page.hud.player.length : 0
            opacity: len > 0 ? 1 : 0.4
            T { text: page.hud.clock((seek.dragValue >= 0 ? seek.dragValue : seek.value) / 1e6); px: 11; dim: 0.7 }
            Ticks {
                id: seek
                Layout.fillWidth: true
                count: 48; max: Math.max(1, parent.len); value: page.hud.player ? page.hud.player.position : 0
                interactive: !!page.hud.player && page.hud.player.canSeek && parent.len > 0
                onReleased: v => { page.hud.player.position = Math.round(v) }
            }
            T { text: page.hud.clock(parent.len / 1e6); px: 11; dim: 0.7 }
        }
        Head { Layout.fillWidth: true; text: "LEVELS" }
        GridLayout {
            columns: 3; columnSpacing: 8; rowSpacing: 4
            Btn { icon: page.hud.muted ? "audio-volume-muted" : "audio-volume-high"; iconSize: 14; implicitHeight: 24; on: page.hud.muted; onClicked: page.hud.toggleMute() }
            Ticks { Layout.fillWidth: true; count: 45; max: 150; mark: 100; wheelStep: 5; value: page.hud.muted ? 0 : page.hud.volume; onMoved: v => page.hud.setVolume(v) }
            T { Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight; text: Math.round(page.hud.volume) + "%"; px: 12 }
            Btn { icon: "brightness-high-symbolic"; iconSize: 14; implicitHeight: 24; onClicked: page.hud.setBrightness(page.st.brightmax / 2) }
            Ticks { id: br; Layout.fillWidth: true; count: 45; max: Number(page.st.brightmax) || 1; value: Number(page.st.bright) || 0; onMoved: v => page.hud.setBrightness(Math.max(max * 0.02, v)); onReleased: page.hud.refresh() }
            T { Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight; text: Math.round(br.shown / br.max * 100) + "%"; px: 12 }
        }
        Head { Layout.fillWidth: true; text: "POINTER" }
        RowLayout {
            Layout.fillHeight: false
            spacing: 6; uniformCellSizes: true
            Repeater {
                model: [{ id: "Aero-Glass", name: "Glass", pic: "img/glass.png" }, { id: "Bibata-Modern-Ice", name: "Ice", pic: "img/ice.png" }]
                PointerCard {
                    required property var modelData
                    Layout.fillWidth: true
                    pic: Qt.resolvedUrl(modelData.pic); name: modelData.name
                    on: page.st.cursor === modelData.id
                    onClicked: if (!on) page.hud.setCursor(modelData.id)
                }
            }
        }
        Item { Layout.fillHeight: true }
    }
    ColumnLayout {
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: 9
        Head { Layout.fillWidth: true; text: "CONTROL" }
        GridLayout {
            Layout.fillWidth: true
            columns: 3; columnSpacing: 6; rowSpacing: 6; uniformCellWidths: true
            Tile { Layout.fillWidth: true; icon: "network-wireless"; title: "WI-FI"; sub: page.st.wifi === "on" ? (page.st.ssid || "Not connected") : "Off"; on: page.st.wifi === "on"; busy: !!page.hud.busy.wifi; onClicked: page.hud.toggle("wifi") }
            Tile { Layout.fillWidth: true; icon: "network-bluetooth"; title: "BLUETOOTH"; sub: page.st.bt === "on" ? (page.st.btdev || "On") : "Off"; on: page.st.bt === "on"; busy: !!page.hud.busy.bt; onClicked: page.hud.toggle("bt") }
            Tile { Layout.fillWidth: true; icon: "network-wireless-hotspot"; title: "HOTSPOT"; sub: page.st.hotspot === "on" ? "Sharing" : "Off"; on: page.st.hotspot === "on"; busy: !!page.hud.busy.hotspot; onClicked: page.hud.toggle("hotspot") }
            Tile { Layout.fillWidth: true; icon: "notifications-disabled"; title: "DO NOT DISTURB"; sub: page.hud.dnd ? "On" : "Off"; on: page.hud.dnd; onClicked: page.hud.dndToggled() }
            Tile { Layout.fillWidth: true; icon: "redshift-status-on"; title: "NIGHT LIGHT"; sub: page.st.night === "on" ? "On" : "Off"; on: page.st.night === "on"; busy: !!page.hud.busy.night; onClicked: page.hud.toggle("night") }
            Tile { Layout.fillWidth: true; icon: page.st.mic === "on" ? "audio-input-microphone" : "microphone-sensitivity-muted"; title: "MICROPHONE"; sub: page.st.mic === "on" ? "Live" : "Muted"; on: page.st.mic === "on"; busy: !!page.hud.busy.mic; onClicked: page.hud.toggle("mic") }
            Tile { Layout.fillWidth: true; icon: "system-suspend-inhibited"; title: "STAY AWAKE"; sub: page.st.awake === "on" ? "On" : "Off"; on: page.st.awake === "on"; busy: !!page.hud.busy.awake; onClicked: page.hud.toggle("awake") }
            Tile { Layout.fillWidth: true; icon: "speedometer"; title: "POWER MODE"; sub: ({ "performance": "Performance", "balanced": "Balanced", "power-saver": "Power saver" })[page.st.profile] || ""; busy: !!page.hud.busy.profile; onClicked: page.hud.toggle("profile") }
            Tile { Layout.fillWidth: true; icon: "battery-full"; title: "BATTERY " + (page.st.bat || "--") + "%"; sub: page.st.batstate || ""; onClicked: page.hud.refresh() }
        }
        Head { Layout.fillWidth: true; text: "LAUNCH" }
        Row {
            spacing: 6
            Repeater {
                model: page.hud.apps
                Btn { required property var modelData; icon: modelData.icon; tint: false; iconSize: 26; implicitWidth: 46; implicitHeight: 42; onClicked: page.hud.act("launch", modelData.id) }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Btn { icon: "camera-photo-symbolic"; text: "Capture"; onClicked: page.hud.act("shot") }
            Btn { icon: "media-record-symbolic"; text: "Record"; onClicked: page.hud.act("record") }
            Btn { icon: "color-picker"; text: "Color"; onClicked: page.hud.act("color") }
            Btn { icon: "preferences-desktop-theme-global"; text: "Theme"; onClicked: page.hud.act("theme") }
            Btn { icon: "system-lock-screen"; text: "Lock"; onClicked: page.hud.act("lock") }
            Btn { icon: "system-suspend"; text: "Sleep"; onClicked: page.hud.act("sleep") }
            Btn { icon: "system-shutdown"; text: "Power"; onClicked: page.hud.act("power") }
        }
        Head { Layout.fillWidth: true; text: "LOOK" }
        Looks { hud: page.hud }
        Item { Layout.fillHeight: true }
    }
}
