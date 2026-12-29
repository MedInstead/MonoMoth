import QtQuick
import Quickshell.Io

// Side panel with everything the laptop measures: processor, memory, disks, graphics, network, power.
Card {
    id: w
    property var core
    property var s: ({})
    property var cpuPast: []
    property var netPast: []
    readonly property real peak: Math.max(64, Math.max.apply(null, netPast.length ? netPast : [0]))
    readonly property int keep: 48
    title: "TELEMETRY"
    tag: s.uptime ? "UP " + s.uptime : ""

    function push(list, v) {
        var l = list.concat([v])
        return l.length > keep ? l.slice(l.length - keep) : l
    }

    Process {
        running: w.visible && !!w.core && !w.core.hidden
        command: [w.core ? w.core.scriptsDir + "/hud-stats.sh" : "true"]
        stdout: SplitParser {
            onRead: function(line) {
                try {
                    var d = JSON.parse(line)
                    w.s = d
                    w.cpuPast = w.push(w.cpuPast, d.cpu)
                    w.netPast = w.push(w.netPast, d.net_down_kb)
                } catch (err) {
                }
            }
        }
    }

    component Row_: Item {
        property string k
        property string t
        property real v: -1
        property bool warn: false
        width: list.width
        height: v >= 0 ? 32 : 19
        Text { text: parent.k; font.family: "Michroma"; font.pixelSize: 8; color: w.pal.muted; y: 3 }
        Text { anchors.right: parent.right; text: parent.t; font.family: "JetBrainsMono Nerd Font"; font.weight: Font.Bold; font.pixelSize: 11; color: parent.warn ? w.pal.bad : w.pal.ink }
        GelBar { visible: parent.v >= 0; y: 18; width: parent.width; height: 8; pal: w.pal; value: parent.v; tone: parent.warn ? w.pal.bad : "transparent" }
    }

    component Trace: Canvas {
        id: trace
        property var past: []
        property real full: 100
        width: list.width
        height: 34
        onPastChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            var c = getContext("2d")
            c.reset()
            if (past.length < 2) return
            var step = width / (w.keep - 1), x0 = width - (past.length - 1) * step, i
            var col = Qt.color(w.pal.sky)
            c.beginPath()
            c.moveTo(x0, height)
            for (i = 0; i < past.length; i++) c.lineTo(x0 + i * step, height - 1 - (height - 3) * Math.min(1, past[i] / full))
            c.lineTo(width, height)
            c.closePath()
            var g = c.createLinearGradient(0, 0, 0, height)
            g.addColorStop(0, Qt.rgba(col.r, col.g, col.b, 0.55))
            g.addColorStop(1, Qt.rgba(col.r, col.g, col.b, 0.08))
            c.fillStyle = g
            c.fill()
            c.beginPath()
            for (i = 0; i < past.length; i++) c.lineTo(x0 + i * step, height - 1 - (height - 3) * Math.min(1, past[i] / full))
            c.strokeStyle = w.pal.accent
            c.lineWidth = 1.5
            c.stroke()
        }
        Connections { target: w; function onPalChanged() { trace.requestPaint() } }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: list.height
        clip: true
        interactive: contentHeight > height
        Column {
            id: list
            width: parent.width
            spacing: 5
            Row_ { k: w.s.cpu_short || "CPU"; t: (w.s.cpu || 0) + "%"; v: (w.s.cpu || 0) / 100; warn: (w.s.cpu || 0) > 90 }
            Trace { past: w.cpuPast }
            Row_ { k: "CLOCK"; t: (w.s.cpu_freq || "0") + " GHz" }
            Row_ { k: "TEMPERATURE"; visible: (w.s.cpu_temp || 0) > 0; t: (w.s.cpu_temp || 0) + "°C"; warn: (w.s.cpu_temp || 0) > 88 }
            Row_ { k: "LOAD"; t: w.s.load || "0" }
            DashLine { width: parent.width; color: w.pal.sep }
            Row_ { k: "MEMORY"; t: (w.s.mem_used || 0) + " / " + (w.s.mem_total || 0) + " GB"; v: (w.s.mem || 0) / 100; warn: (w.s.mem || 0) > 90 }
            Row_ { k: "DISK"; t: (w.s.disk_used || 0) + " / " + (w.s.disk_total || 0); v: (w.s.disk || 0) / 100; warn: (w.s.disk || 0) > 92 }
            DashLine { width: parent.width; color: w.pal.sep }
            Row_ { k: w.s.igpu_name || "GRAPHICS"; t: (w.s.igpu_mhz || 0) + " MHz"; v: (w.s.igpu_pct || 0) / 100 }
            Row_ { visible: !!w.s.dgpu_name; k: w.s.dgpu_name || ""; t: w.s.dgpu === "active" ? "ACTIVE" : w.s.dgpu === "suspended" ? "ASLEEP" : (w.s.dgpu || "").toUpperCase() }
            DashLine { width: parent.width; color: w.pal.sep }
            Row_ { k: "DOWNLOAD"; t: w.s.net_down || "0 KB/s" }
            Trace { past: w.netPast; full: w.peak }
            Row_ { k: "UPLOAD"; t: w.s.net_up || "0 KB/s" }
            DashLine { width: parent.width; color: w.pal.sep }
            Row_ { k: w.s.bat_status || "POWER"; t: (w.s.bat || 0) + "%" + (Number(w.s.bat_watts) > 0 ? "  " + w.s.bat_watts + " W" : ""); v: (w.s.bat || 0) / 100; warn: w.s.bat_status === "ON BATTERY" && w.s.bat < 15 }
            Row_ { visible: !!w.s.bat_time && w.s.bat_time !== "--"; k: "TIME LEFT"; t: w.s.bat_time || "" }
        }
    }
}
