import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.private.volume as Vol
// Shared data and actions for every page.
Item {
    id: hud
    visible: false
    property bool open: false
    property var clipModel: null
    property var notifModel: null
    property bool dnd: false
    property string notes: ""
    property string appList: ""
    property bool attached: false
    property bool hoverOpen: false
    property bool blur: true
    property bool toasts: true
    property int openDelay: 180
    property int closeDelay: 450
    readonly property bool gaming: gameUnit.item ? gameUnit.item.on : false // game mode and Power Saver: hold still
    readonly property bool gameMode: gameUnit.item ? gameUnit.item.game : false
    readonly property bool saving: gameUnit.item ? gameUnit.item.saver : false
    onSavingChanged: run(["saver"]) // Aero's phone and desktop widgets rest too
    Loader { id: gameUnit; source: "Gaming.qml" }
    property int transparency: 0                     // percent, for the mode in use
    readonly property color ground: Qt.rgba(11 / 255, 11 / 255, 13 / 255, 1 - transparency / 100)
    signal optionToggled(string name)
    signal optionSet(string name, int value)
    signal dndToggled()
    signal closeRequested()
    readonly property string ctl: "bash " + q(Qt.resolvedUrl("../scripts/ctl.sh").toString().replace(/^file:\/\//, ""))

    // ---- commands
    property int seq: 0
    property var callbacks: ({})
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function run(args, cb) {
        const cmd = ctl + " " + args.map(q).join(" ") + " #" + (++seq);
        if (cb) callbacks[cmd] = cb;
        exec.connectSource(cmd);
    }
    P5.DataSource {
        id: exec
        engine: "executable"
        onNewData: (src, d) => {
            disconnectSource(src);
            const cb = hud.callbacks[src];
            delete hud.callbacks[src];
            if (d["exit code"] && d["stderr"]) console.warn("HUD Island:", d["stderr"].trim());
            if (cb) cb((d["stdout"] || "").trim());
        }
    }

    // ---- system state
    property var st: ({})
    property var busy: ({})
    property var apps: []
    property double cursorSetAt: 0 // answers asked for before this still carry the old pointer
    function refresh() {
        const asked = Date.now();
        run(["state"], out => {
            const o = {};
            for (const l of out.split("\n")) { const i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1) }
            if (asked < hud.cursorSetAt) o.cursor = hud.st.cursor;
            hud.st = o;
        });
    }
    function toggle(what) {
        hud.busy = Object.assign({}, hud.busy, { [what]: true });
        run([what], () => { hud.busy = Object.assign({}, hud.busy, { [what]: false }); hud.refresh(); settle.restart() });
    }
    function setCursor(id) {
        hud.st = Object.assign({}, hud.st, { cursor: id });
        cursorSetAt = Infinity;
        applyCursor.restart();
    }
    Timer { id: applyCursor; interval: 250; onTriggered: { const id = hud.st.cursor; hud.run(["cursor", id], () => { if (!applyCursor.running) { hud.cursorSetAt = Date.now(); settle.restart() } }) } } // clicking on quickly only sets the last one
    property var pointers: [] // every pointer theme in the user's icon folders: { id, name, pic }
    function loadPointers() { run(["pointers"], out => { const l = out.split("\n").filter(l => l).map(l => { const p = l.split("|"); return { id: p[0], name: p[1], pic: "file://" + p[2] } }); if (JSON.stringify(l) !== JSON.stringify(hud.pointers)) hud.pointers = l }) }
    function nextCursor(by) { const n = pointers.length; if (!n) return; const i = pointers.findIndex(p => p.id === st.cursor); setCursor(pointers[i < 0 ? 0 : (i + by + n) % n].id) }
    function act(what, arg) { closeRequested(); later.args = arg === undefined ? [what] : [what, arg]; later.restart() }
    Timer { id: later; property var args: []; interval: 300; onTriggered: hud.run(args) }
    Timer { id: settle; interval: 1500; onTriggered: hud.refresh() }
    Timer { interval: 4000; repeat: true; running: hud.open; onTriggered: hud.refresh() }
    onOpenChanged: if (open) { refresh(); loadPointers(); now = new Date() }
    onAppListChanged: loadApps()
    function loadApps() {
        if (appList) run(["apps"].concat(appList.split(",")), out => { hud.apps = out.split("\n").filter(l => l).map(l => { const p = l.split("|"); return { id: p[0], name: p[1], icon: p[2] } }) });
    }
    property real pendingBright: -1
    function setBrightness(v) { pendingBright = Math.round(v); if (!brightTimer.running) brightTimer.start() }
    Timer { id: brightTimer; interval: 80; onTriggered: hud.run(["bright", hud.pendingBright]) }

    // ---- sound
    readonly property var sink: Vol.PreferredDevice.sink
    readonly property real volume: sink ? sink.volume / Vol.PulseAudio.NormalVolume * 100 : 0
    readonly property bool muted: sink ? sink.muted : false
    function setVolume(pct) { if (sink) { sink.muted = false; sink.volume = Math.round(Math.max(0, Math.min(150, pct)) / 100 * Vol.PulseAudio.NormalVolume) } }
    function toggleMute() { if (sink) sink.muted = !sink.muted }

    // ---- media
    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property bool playing: player ? player.playbackStatus === Mpris.PlaybackStatus.Playing : false
    readonly property string track: player ? (player.track || "") : ""
    readonly property string artist: player ? (player.artist || "") : ""
    readonly property bool shuffle: player ? player.shuffle === Mpris.ShuffleStatus.On : false
    readonly property bool looping: player ? (player.loopStatus === Mpris.LoopStatus.Playlist || player.loopStatus === Mpris.LoopStatus.Track) : false
    function toggleShuffle() { if (player) player.shuffle = shuffle ? Mpris.ShuffleStatus.Off : Mpris.ShuffleStatus.On }
    function toggleLoop() { if (player) player.loopStatus = looping ? Mpris.LoopStatus.None : Mpris.LoopStatus.Playlist }
    Timer { interval: 1000; repeat: true; running: hud.open && hud.playing; triggeredOnStart: true; onTriggered: if (hud.player) hud.player.updatePosition() }

    // ---- idle art: a moth that flutters and a skull that blinks, taking turns. All frames are 5 wide.
    readonly property bool idle: !(playing && track !== "") && timerLeft === 0
    readonly property var art: [
        { rest: "\\(\")/", move: ["-(\")-", "/(\")\\", "-(\")-", "\\(\")/", "-(\")-", "/(\")\\", "-(\")-"] },
        { rest: "(o_o)", move: ["(-_-)", "(o_o)", "(-_-)", "(x_x)", "(x_x)", "(x_x)", "(-_-)"] }
    ]
    property int artIndex: 0
    property int artFrame: -1
    property int artRounds: 0
    readonly property string idleArt: "-=[ " + (artFrame < 0 ? art[artIndex].rest : art[artIndex].move[artFrame]) + " ]=-"
    Timer { // waits a few seconds, then plays a short burst
        running: hud.idle && !hud.gaming; repeat: true
        interval: hud.artFrame < 0 ? 5000 : 130
        onTriggered: {
            if (hud.artFrame + 1 < hud.art[hud.artIndex].move.length) { hud.artFrame++; return }
            hud.artFrame = -1;
            if (++hud.artRounds >= 4) { hud.artRounds = 0; hud.artIndex = (hud.artIndex + 1) % hud.art.length }
        }
    }

    // ---- clock and countdown
    property date now: new Date()
    property double timerEnd: 0
    readonly property int timerLeft: timerEnd > 0 ? Math.max(0, Math.ceil((timerEnd - now.getTime()) / 1000)) : 0
    Timer {
        interval: 1000; repeat: true; running: hud.open || hud.timerEnd > 0
        onTriggered: {
            hud.now = new Date();
            if (hud.timerEnd > 0 && hud.now.getTime() >= hud.timerEnd) { hud.timerEnd = 0; hud.run(["notify", "Timer finished", "Time is up."]) }
        }
    }
    function startTimer(min) { now = new Date(); timerEnd = Date.now() + min * 60000 }
    function clock(s) { s = Math.max(0, Math.floor(s)); const h = Math.floor(s / 3600), p = n => String(n).padStart(2, "0"); return (h ? h + ":" : "") + p(Math.floor(s / 60) % 60) + ":" + p(s % 60) }
}
