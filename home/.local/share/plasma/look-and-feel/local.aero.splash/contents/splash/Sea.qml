import QtQuick
// The aquarium of the login, startup and lock screens. One clock moves everything.
Item {
    id: sea
    property real level: 0.45                // how full: 0 empty .. 1 up to the top edge (a little more floods it)
    property bool night: false
    property var pal: ({})
    property real k: 1
    property point pointer: Qt.point(-1, -1)
    property bool quick: true                // full speed while someone is here
    property real alarm: 0
    property real amp: 1
    property bool full: true                 // sand and plants
    readonly property bool plain: GraphicsInfo.api === GraphicsInfo.Software
    readonly property real surface: height * (1 - level)
    readonly property real ground: height - 96 * k
    property real t: 0
    property double seen: 0
    property var food: []
    property var air: []
    readonly property var cast: night
        ? [["jelly", 250, 0.0], ["jelly", 170, 0.45], ["jelly", 120, 0.8], ["clown", 124, 0.05], ["tang", 116, 0.3], ["lemon", 92, 0.5], ["neon", 62, 0.1], ["neon", 58, 0.2], ["neon", 54, 0.3], ["neon", 60, 0.15], ["neon", 50, 0.4], ["neon", 56, 0.25]]
        : [["clown", 148, 0.0], ["clown", 104, 0.35], ["tang", 156, 0.12], ["tang", 98, 0.6], ["lemon", 130, 0.08], ["lemon", 84, 0.65], ["neon", 66, 0.1], ["neon", 60, 0.2], ["neon", 56, 0.3], ["neon", 62, 0.15], ["neon", 52, 0.4], ["neon", 58, 0.25]]
    function mixed(a, b, x) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * x, a.g + (b.g - a.g) * x, a.b + (b.b - a.b) * x, 1) }
    readonly property color high: night ? mixed(pal.blue, "#04102c", 0.35) : mixed(pal.sky, "#ffffff", 0.18)
    readonly property color low: night ? mixed(pal.shell4, "#01040f", 0.35) : mixed(pal.accent, pal.blue, 0.35)
    onPointerChanged: seen = Date.now()
    Behavior on alarm { NumberAnimation { duration: 240 } }
    Behavior on amp { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }

    // ---- what the screens call
    function feed(x, y) { if (food.length < 40) food.push({ x: x, y: y, v: 0.6, s: 3 + Math.random() * 2.5, w: Math.random() * 6 }) }
    function puff(x, y, n) { for (let i = 0; i < n && air.length < 60; i++) air.push({ x: x + (Math.random() - 0.5) * 70 * k, y: y + (Math.random() - 0.5) * 24 * k, r: (3 + Math.random() * 11) * k, w: Math.random() * 6, v: 1 + Math.random() }) }
    function scare(x, y) {
        for (let i = 0; i < swimmers.count; i++) { const f = swimmers.itemAt(i); if (!f) continue; const a = Math.atan2(f.y - y, f.x - x), p = f.jelly ? 3 : 21; f.m.vx = Math.cos(a) * p; f.m.vy = Math.sin(a) * p * 0.6; f.m.dir = f.m.vx < 0 ? -1 : 1; f.m.hop = 34 }
        amp = 4.5; alarm = 1; settle.restart();
    }
    Timer { id: settle; interval: 1100; onTriggered: { sea.amp = 1; sea.alarm = 0 } }

    property bool begun: false
    function begin() {
        if (begun || width < 2 || height < 2 || swimmers.count < sea.cast.length) return;
        begun = true;
        for (let i = 0; i < swimmers.count; i++) { const f = swimmers.itemAt(i), d = Math.random() < 0.5 ? -1 : 1; f.x = width * ((i * 0.381 + 0.13) % 1); f.m = { vx: d, vy: 0, dir: d, want: (i * 0.277 + 0.2) % 1, pace: 0.75 + ((i * 7) % 5) * 0.13, hop: 0 }; f.turn = d; f.phase = i * 1.7; f.y = height * 0.6 + (ground - height * 0.6) * f.m.want }
    }
    Component.onCompleted: Qt.callLater(begin)
    onWidthChanged: Qt.callLater(begin)
    onHeightChanged: Qt.callLater(begin)
    Timer { interval: sea.quick ? 33 : 50; repeat: true; running: sea.visible && sea.width > 0; onTriggered: sea.step(interval / 33) }

    function step(h) {
        t += 0.033 * h;
        const W = width, top = surface + 34 * k, low = Math.max(top + 10, ground), here = Date.now() - seen < 4500 && pointer.x >= 0 && pointer.y > surface;
        // food sinks, slower in the water
        for (const c of food) { const wet = c.y > surface; c.v = wet ? 0.9 * k : c.v + 0.9 * k; c.y += c.v * h; if (wet) c.x += Math.sin(t * 2 + c.w) * 0.5 * k; c.old = (c.old || 0) + (c.y >= ground + 40 * k ? 1 : 0) }
        food = food.filter(c => (c.old || 0) < 90);
        for (let i = 0; i < swimmers.count; i++) {
            const f = swimmers.itemAt(i), m = f.m; if (!f) continue;
            const s = (1.15 - f.deep * 0.5) * k * m.pace;
            if (f.jelly) { // drifts and pumps
                f.phase += 0.055 * h; const push = Math.max(0, Math.cos(f.phase)); m.vx += (m.dir * 0.35 * k - m.vx) * 0.03; m.vy += ((low - f.y) * -0.0004 - push * 0.05 * k + 0.028 * k) * h;
                if (f.y < top + f.height * 0.42) m.vy += 0.05 * k; if (f.y > low - f.height * 0.3) m.vy -= 0.06 * k; m.vy *= 0.97; f.x += m.vx * h; f.y = Math.max(surface + f.height * 0.54, f.y + m.vy * h); if (f.y <= surface + f.height * 0.56 && m.vy < 0) m.vy *= 0.6; f.rotation = Math.max(-16, Math.min(16, m.vx * 6 / k));
            } else {
                let gx = f.x + m.dir * 400, gy = top + (low - top) * (0.06 + 0.88 * m.want) + Math.sin(t * 0.5 + i * 2) * 26 * k, v = 1.5, best = 520 * k, bite = null;
                if (m.hop > 0) m.hop -= h;
                else {
                    for (const c of food) { if (c.y < surface) continue; const d = Math.hypot(c.x - f.x, c.y - f.y); if (d < best) { best = d; bite = c } }
                    if (bite) { gx = bite.x; gy = bite.y; v = 5.2; if (best < f.width * 0.42) { bite.old = 999; puff(bite.x, bite.y, 1) } }
                    else if (here && f.deep < 0.5) { const a = i * 2.4 + t * 0.35, r = (90 + (i % 4) * 46) * k; gx = pointer.x + Math.cos(a) * r * 1.6; gy = pointer.y + Math.sin(a) * r * 0.7; v = 2.9 }
                    const dx = gx - f.x, dy = gy - f.y, d = Math.max(1, Math.hypot(dx, dy)), near = Math.min(1, d / (120 * k));
                    m.vx += (dx / d * v * s * (0.25 + 0.75 * near) - m.vx) * 0.06 * h; m.vy += (dy / d * v * s * 0.7 * near - m.vy) * 0.06 * h;
                }
                for (let j = 0; j < swimmers.count; j++) { if (j === i) continue; const o = swimmers.itemAt(j), x = f.x - o.x, y = f.y - o.y, d = Math.hypot(x, y), r = (f.width + o.width) * 0.42; if (d < r && d > 0.1 && Math.abs(f.deep - o.deep) < 0.5) { m.vx += x / d * 0.10 * k; m.vy += y / d * 0.16 * k } }
                if (m.hop > 0) { m.vx *= 0.955; m.vy *= 0.94 }
                f.x += m.vx * h; f.y = Math.max(top, Math.min(Math.max(low, top + 2), f.y + m.vy * h));
                if (Math.abs(m.vx) > 0.25 * k) { const want = m.vx < 0 ? -1 : 1; f.turn += (want - f.turn) * 0.13 * h }
                const speed = Math.hypot(m.vx, m.vy) / k; f.phase += (0.14 + speed * 0.075) * h; f.beat = Math.min(1.25, 0.6 + speed * 0.13);
                f.rotation = Math.max(-24, Math.min(24, Math.atan2(m.vy, Math.abs(m.vx) + 1.2 * k) * 40)) * (f.turn < 0 ? -1 : 1);
                if (Math.random() < 0.0016) { m.want = Math.random() } if (Math.random() < 0.0009) m.dir = -m.dir;
            }
            if (f.x < -f.width * 0.7) { if (m.vx < 0) { m.dir = 1; m.want = Math.random(); if (f.jelly) f.x = -f.width * 0.7 } } else if (f.x > W + f.width * 0.7) { if (m.vx > 0) { m.dir = -1; m.want = Math.random() } }
        }
        if (Math.random() < 0.05 * h && air.length < 40) puff(W * [0.17, 0.27, 0.63, 0.77, 0.9][Math.floor(Math.random() * 5)], ground + 30 * k, 1);
        for (const o of air) o.y -= (1.3 * o.v + o.r * 0.11) * h;
        air = air.filter(o => o.y - o.r > surface);
        for (let i = 0; i < bubbles.count; i++) { const b = bubbles.itemAt(i), o = air[i]; b.visible = !!o; if (o) { b.width = o.r * 2; b.x = o.x - o.r + Math.sin(t * 2.4 + o.w) * 5 * k; b.y = o.y - o.r } }
        for (let i = 0; i < crumbs.count; i++) { const b = crumbs.itemAt(i), c = food[i]; b.visible = !!c && c.old !== 999; if (c) { b.width = c.s * 2 * k; b.x = c.x - c.s * k; b.y = c.y - c.s * k } }
    }

    component Plant: Item {
        id: pl
        property string kind: "weed1"
        property real at: 0
        property real h: 260
        property real seed: 0
        width: h * sea.k * 0.545; height: h * sea.k; x: sea.width * at - width / 2; y: sea.height - height - 44 * sea.k
        Image { id: leaf; anchors.fill: parent; source: pl.kind + ".png"; visible: sea.plain; mipmap: true }
        ShaderEffect { anchors.fill: parent; visible: !sea.plain; property variant source: leaf; property real time: sea.t + pl.seed; property real push: 1 + (sea.amp - 1) * 0.25; fragmentShader: "weed.frag.qsb" }
    }
    // the far side, seen through the water. It sinks away when the tank is emptied.
    Item {
        width: parent.width; height: parent.height; visible: sea.full
        y: Math.max(0, 0.20 - sea.level) * 1700 * sea.k
        Plant { at: 0.045; h: 300; seed: 1 } Plant { kind: "weed2"; at: 0.12; h: 230; seed: 3 } Plant { kind: "weed3"; at: 0.215; h: 150; seed: 5 }
        Plant { kind: "weed3"; at: 0.70; h: 170; seed: 2 } Plant { at: 0.865; h: 270; seed: 4 } Plant { kind: "weed2"; at: 0.955; h: 350; seed: 6 }
        Image { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 200 * sea.k; source: "floor.png"; mipmap: true }
    }
    Rectangle { visible: sea.plain; y: sea.surface; width: parent.width; height: parent.height - y; gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(sea.high, 0.5) } GradientStop { position: 1; color: Qt.alpha(sea.low, 0.8) } } }
    ShaderEffect {
        anchors.fill: parent; visible: !sea.plain
        property real time: sea.t
        property real level: sea.level
        property real amp: sea.amp
        property real alarm: sea.alarm
        property real glow: sea.night ? 0.55 : 1
        property size res: Qt.size(width, height)
        property color shoal: Qt.alpha(sea.high, sea.night ? 0.60 : 0.42)
        property color abyss: Qt.alpha(sea.low, sea.night ? 0.74 : 0.60)
        property color light: sea.night ? sea.pal.sky : sea.mixed(sea.pal.fill0, "#ffffff", 0.65)
        fragmentShader: "water.frag.qsb"
    }
    Repeater { id: crumbs; model: 40; Rectangle { visible: false; height: width; radius: width * 0.35; color: "#ffb04a"; border { width: 1; color: "#b0601a" } } }
    Repeater {
        id: swimmers
        model: sea.cast
        Fish { required property var modelData; required property int index
            kind: modelData[0]; size: modelData[1] * 1.12 * sea.k; deep: modelData[2]; z: 1 - deep; plain: sea.plain; water: sea.mixed(sea.high, sea.low, 0.5); tint: sea.pal.sky; tintBy: jelly ? 0.35 : 0
            opacity: jelly ? 0.92 : 1 }
    }
    Repeater { id: bubbles; model: 60
        Rectangle { visible: false; z: 2; height: width; radius: width / 2; color: "#20ffffff"; border { width: Math.max(1, sea.k); color: "#b0ffffff" }
            Rectangle { x: parent.width * 0.2; y: parent.height * 0.16; width: parent.width * 0.3; height: parent.height * 0.18; radius: height / 2; rotation: -32; color: "#d0ffffff" } } }
}
