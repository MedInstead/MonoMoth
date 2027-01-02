import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.private.mpris as Mpris
import "lrc.js" as Lrc
// Finds the player with a local file (or a YouTube video in a browser), its lyrics, and the position in the song.
Item {
    id: src
    property bool wanted: true
    onWantedChanged: if (wanted) look.restart(); else { look.stop(); again.stop(); soon.stop() }
    property bool web: true
    onWebChanged: look.restart()
    property bool online: false // the current one is a browser video
    property var player: null
    property var data_: ({ synced: false, lines: [] })
    property bool loading: false
    readonly property bool local: player !== null
    readonly property var lines: data_.lines
    readonly property bool synced: data_.synced
    readonly property bool playing: player ? player.playbackStatus === Mpris.PlaybackStatus.Playing : false
    readonly property bool canSeek: player ? player.canSeek : false
    readonly property string track: player ? player.track || "" : ""
    readonly property string artist: player ? player.artist || "" : ""
    readonly property real length: player ? player.length / 1e6 : 0
    property real pos: 0
    property int line: -1
    property real base: 0
    property double stamp: 0
    function seek(s) { if (player && player.canSeek) { player.position = Math.round(s * 1e6); base = s; stamp = Date.now(); tick() } }
    function rebase() {
        let p = player ? player.position / 1e6 : 0;
        if (online && playing) { // browsers only tell whole seconds: keep our own clock while it agrees, else nudge it
            const mine = base + (Date.now() - stamp) / 1000 * (player.rate || 1);
            if (mine > p - 1.5 && mine < p + 2.5) p = Math.max(p, Math.min(p + 0.99, mine)); else p += 0.4;
        }
        base = p; stamp = Date.now(); tick();
    }
    function tick() {
        pos = base + (playing ? (Date.now() - stamp) / 1000 * (player.rate || 1) : 0);
        const n = synced ? Lrc.at(lines, pos + 0.15) : -1;
        if (n !== line) line = n;
    }
    onPlayingChanged: { base = pos; stamp = Date.now(); if (player) player.updatePosition() }
    Connections { target: src.player; function onPositionChanged() { src.rebase() } }
    Timer { interval: 100; repeat: true; running: src.wanted && src.playing; onTriggered: src.tick() }
    Timer { interval: src.online ? 600 : 2000; repeat: true; triggeredOnStart: true; running: src.wanted && src.playing; onTriggered: if (src.player) src.player.updatePosition() }

    // any change in any player: look again
    Mpris.Mpris2Model { id: model }
    Instantiator {
        id: all
        model: model
        delegate: QtObject {
            required property var model
            readonly property var c: model.container
            readonly property bool multi: !!model.isMultiplexer
            readonly property string sign: c ? c.track + "|" + c.artist + "|" + c.album + "|" + c.length + "|" + c.playbackStatus : ""
            onSignChanged: look.restart()
        }
        onObjectAdded: look.restart()
        onObjectRemoved: look.restart()
    }
    property int tries: 0
    Timer { id: look; interval: 200; onTriggered: { src.tries = 0; src.fetch() } }
    Timer { id: again; interval: 700; onTriggered: src.fetch() }
    property int serial: 0
    readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("../scripts/lyrics.py")).replace("file://", ""))
    function fetch() { if (!wanted) return; serial++; loading = true; sh.connectSource(command + " #" + serial) }
    readonly property string command: "python3 -I '" + script.replace(/'/g, "'\\''") + "'" + (web ? " --web" : "")
    // looking up a browser video: only once it has stayed for a moment, and once per video
    property string ask: ""
    property var asked: ({})
    Timer { id: soon; interval: 1500; onTriggered: if (/^[0-9a-f]{32}$/.test(src.ask) && !src.asked[src.ask]) { src.asked[src.ask] = true; sh.connectSource(src.command + " --look " + src.ask) } }
    P5.DataSource {
        id: sh
        engine: "executable"
        onNewData: (name, d) => { disconnectSource(name); const l = / --look (\w+)$/.exec(name);
            if (l) { delete src.asked[l[1]]; if (d["exit code"] === 0) src.fetch(); else console.warn("HUD Lyrics: lookup failed") } // failed: tried again at the next change
            else if (name.endsWith("#" + src.serial)) src.got(d.stdout) }
    }
    property string shownFor: ""
    property string shownRaw: ""
    function got(out) {
        let list = []; try { list = JSON.parse(out) } catch (e) { console.warn("HUD Lyrics: could not read players") }
        loading = false;
        const pick = list.find(x => x.status === "Playing") || (player && list.find(x => x.pid === player.instancePid)) || list[0] || null;
        let found = null;
        for (let i = 0; pick && i < all.count; ++i) { const o = all.objectAt(i); if (o && o.c && !o.multi && o.c.instancePid === pick.pid) found = o.c }
        if (pick && (!found || (pick.title && found.track && pick.title !== found.track)) && tries++ < 4) again.restart(); // player is still switching songs
        online = !!(found && pick.web);
        player = found;
        const next = found && pick.ask ? pick.ask : "";
        if (next !== ask) { ask = next; soon.stop() }
        if (ask && !asked[ask]) soon.start();
        const key = found ? pick.pid + "|" + pick.title + "|" + found.length : "";
        if (key === shownFor && (!pick || pick.lyrics === shownRaw)) return;
        shownFor = key; shownRaw = pick ? pick.lyrics : "";
        line = -1; data_ = found ? Lrc.parse(pick.lyrics) : { synced: false, lines: [] };
        if (player) player.updatePosition();
        rebase();
    }
}
