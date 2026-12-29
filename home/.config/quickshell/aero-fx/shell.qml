import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "Pal.js" as Pal

ShellRoot {
    id: shell
    readonly property string home: Quickshell.env("HOME")
    readonly property string aero: home + "/.config/hyper-aero"
    readonly property string scripts: aero + "/scripts"
    readonly property string run: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    property var settings: ({})
    property var profile: ({})
    property string accent: "blue"
    property bool night: false
    readonly property var pal: Pal.make(night, accent)
    readonly property bool lite: profile.name === "ligero"
    readonly property int fps: Math.max(0, profile.fx_fps === undefined ? (lite ? 0 : 24) : profile.fx_fps)
    readonly property bool glowOn: settings["fx.glow"] !== false && fps > 0
    readonly property bool playing: anyPlaying(Mpris.players.values)
    readonly property bool listening: glowOn && playing
    property var bars: []
    property real level: 0
    property var win: null
    property bool moving: false
    property int cur: 0
    readonly property bool glowShown: listening && level > 0.015 && !!win && !fullscreen
    readonly property int rounding: 10 // like the window frames
    readonly property int border: 1
    property bool fullscreen: false
    function anyPlaying(list) {
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].isPlaying) return true
        }
        return false
    }

    function readJson(text, fallback) {
        try {
            return JSON.parse(text) || fallback
        } catch (err) {
            return fallback
        }
    }

    FileView {
        path: shell.aero + "/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: shell.settings = shell.readJson(text(), {})
        onLoadFailed: shell.settings = {}
    }

    FileView {
        path: shell.aero + "/profile.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: shell.profile = shell.readJson(text(), {})
    }

    FileView {
        path: shell.aero + "/theme/accent"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: shell.accent = text().trim() || "blue"
    }

    FileView {
        path: shell.aero + "/theme/mode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: shell.night = text().trim() === "night"
    }

    QtObject {
        id: slotA
        property var rect: null
        property string addr: ""
    }

    QtObject {
        id: slotB
        property var rect: null
        property string addr: ""
    }

    function place(w) {
        if (!w) {
            shell.win = null
            return
        }
        var c = shell.cur === 0 ? slotA : slotB
        if (c.addr === w.addr) {
            var p = c.rect
            if (p && Math.abs(p.x - w.x) + Math.abs(p.y - w.y) + Math.abs(p.w - w.w) + Math.abs(p.h - w.h) > 1) {
                shell.moving = true
                moveHold.restart()
            }
            if (!p || p.x !== w.x || p.y !== w.y || p.w !== w.w || p.h !== w.h) c.rect = w
        } else {
            var o = shell.cur === 0 ? slotB : slotA
            o.rect = w
            o.addr = w.addr
            shell.cur = 1 - shell.cur
        }
        shell.win = w
    }

    Timer {
        id: moveHold
        interval: 1200
        onTriggered: shell.moving = false
    }

    Process {
        id: cava
        running: shell.listening
        command: ["sh", "-c", "sed \"s/^framerate = .*/framerate = " + Math.max(10, shell.fps) + "/\" \"$1\" > \"$2\" && exec cava -p \"$2\"", "sh", shell.aero + "/cava-fx.conf", shell.run + "/aero-cava-fx.conf"]
        stdout: SplitParser {
            onRead: function(line) {
                var parts = line.split(";")
                var out = []
                var sum = 0
                for (var i = 0; i < parts.length; i++) {
                    if (!parts[i].length) continue
                    var v = Math.min(1, Number(parts[i]) / 100)
                    out.push(v)
                    sum += v
                }
                shell.bars = out
                var lv = out.length ? sum / out.length : 0
                shell.level = shell.level * 0.6 + lv * 0.4
            }
        }
        onRunningChanged: if (!running) {
            shell.bars = []
            shell.level = 0
        }
    }

    Timer {
        interval: 1500
        repeat: true
        running: shell.listening && !cava.running
        onTriggered: cava.running = true
    }

    Process { // KWin sends every change of the active window
        running: shell.listening
        command: [shell.scripts + "/aero-kwin.py"]
        stdout: SplitParser {
            onRead: function(line) {
                var d = shell.readJson(line, null)
                if (!d) return
                shell.fullscreen = !!d.full
                shell.place(d.active)
            }
        }
        onRunningChanged: if (!running) shell.place(null)
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: scope
            required property var modelData

            Glow {
                screen: scope.modelData
                rect: slotA.rect
                on: shell.glowShown && shell.cur === 0
                bars: shell.bars
                level: shell.level
                radius: shell.rounding + shell.border
                border: shell.border
                pal: shell.pal
                fps: shell.fps
            }

            Glow {
                screen: scope.modelData
                rect: slotB.rect
                on: shell.glowShown && shell.cur === 1
                bars: shell.bars
                level: shell.level
                radius: shell.rounding + shell.border
                border: shell.border
                pal: shell.pal
                fps: shell.fps
            }
        }
    }

    Radial {
        id: radialWin
        pal: shell.pal
        accent: shell.accent
        night: shell.night
        scripts: shell.scripts
        playing: shell.playing
    }

    IpcHandler {
        target: "fx"

        function radial(): void {
            if (radialWin.open) radialWin.close()
            else radialWin.show()
        }

    }
}
