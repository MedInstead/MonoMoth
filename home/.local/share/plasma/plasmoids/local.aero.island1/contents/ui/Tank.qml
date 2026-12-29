import QtQuick
// A little living aquarium. The water stands as high as the volume, the fish hurry when music plays and come to the pointer.
Canvas {
    id: k
    property real level: 0.5        // 0 to 1
    property bool lively: false
    property bool still: false
    property real lure: -1          // pointer position, or below 0
    property bool night: A.night
    property color sky: A.sky
    property color sel: A.sel
    property real t: 0
    property real high: level
    Behavior on high { NumberAnimation { duration: 700; easing.type: Easing.OutBack } }
    property var fish: [
        { x: 0.25, y: 0.42, d: 1, v: 0.40, s: 1.0, c: ["#ffb347", "#ff7a1a"], b: 0 },
        { x: 0.70, y: 0.66, d: -1, v: 0.30, s: 0.78, c: ["#fff27a", "#f5b800"], b: 2 },
        { x: 0.48, y: 0.55, d: 1, v: 0.52, s: 0.62, c: ["#8df0ff", "#1aa3e0"], b: 4 } ]
    property var air: []
    Timer { interval: 50; repeat: true; running: k.visible && !k.still; onTriggered: { k.step(); k.requestPaint() } }
    function surface(x) { return height * (1 - (0.50 + 0.34 * Math.max(0, Math.min(1.1, high)))) + Math.sin(x * 0.055 + t * 1.7) * 1.1 + Math.sin(x * 0.11 - t * 1.1) * 0.6 }
    function step() {
        t += 0.05;
        const pace = lively ? 1.9 : 1, n = width > 110 ? 3 : 1;
        for (let i = 0; i < n; i++) {
            const f = fish[i];
            if (lure >= 0) { const gap = lure - f.x * width - (i - 1) * 16; if (Math.abs(gap) > 8) f.d = gap > 0 ? 1 : -1 }
            f.b += 0.35 * pace;
            f.turn = (f.turn === undefined ? f.d : f.turn) + (f.d - (f.turn === undefined ? f.d : f.turn)) * 0.25;
            f.x += f.turn * f.v * pace * (lure >= 0 ? 2.4 : 1) / width;
            const edge = 13 / width;
            if (f.x < edge) f.d = 1; else if (f.x > 1 - edge) f.d = -1;
        }
        if (air.length < 9 && Math.random() < (lively ? 0.20 : 0.07)) air.push({ x: Math.random() < 0.5 ? 0.86 : Math.random(), y: height - 3, r: 0.8 + Math.random() * 1.5, w: Math.random() * 6 });
        for (const o of air) o.y -= 0.28 + o.r * 0.12;
        air = air.filter(o => o.y - o.r > surface(o.x * width) + 0.5);
    }
    function swim(c, f) {
        const top = surface(f.x * width) + 6 * f.s, low = height - 6 * f.s, y = Math.max(top, Math.min(low, height * f.y + Math.sin(t * 0.8 + f.b * 0.1) * 1.6)), beat = Math.sin(f.b) * 0.5;
        c.save(); c.translate(f.x * width, y); c.scale(f.turn * f.s || 0.01, f.s);
        const g = c.createLinearGradient(0, -5, 0, 5); g.addColorStop(0, f.c[0]); g.addColorStop(1, f.c[1]); c.fillStyle = g;
        c.beginPath(); c.moveTo(-6, 0); c.quadraticCurveTo(-9, -2 + beat, -12.5 - beat, -4.6 + beat * 2); c.quadraticCurveTo(-10.6, 0, -12.5 + beat, 4.6 + beat * 2); c.quadraticCurveTo(-9, 2 + beat, -6, 0); c.fill(); // tail
        c.beginPath(); c.moveTo(-4, -3.4); c.quadraticCurveTo(-1, -8, 3, -4); c.closePath(); c.fill(); // back fin
        c.beginPath(); c.moveTo(8.5, 0.3); c.bezierCurveTo(6, -6.2, -3, -6, -7.5, 0); c.bezierCurveTo(-3, 6, 6, 6.2, 8.5, 0.3); c.fill();
        c.strokeStyle = "#e8ffffff"; c.lineWidth = 1.7; c.beginPath(); c.moveTo(2.2, -4.3); c.quadraticCurveTo(0.6, 0, 2.2, 4.4); c.stroke(); // stripe
        c.fillStyle = "#70ffffff"; c.beginPath(); c.ellipse(-3.5, -3.8, 8, 2.2); c.fill(); // shine
        c.fillStyle = "#10243a"; c.beginPath(); c.arc(5.3, -1.1, 1.15, 0, 7); c.fill(); c.fillStyle = "#ffffff"; c.beginPath(); c.arc(5.6, -1.5, 0.45, 0, 7); c.fill();
        c.restore();
    }
    function weed(c, x, tall, a, b) {
        c.strokeStyle = b; c.lineCap = "round";
        for (let i = -1; i < 2; i++) { const s = Math.sin(t * 1.2 + i + x) * 2.2; c.lineWidth = 2.1 - Math.abs(i) * 0.5; c.strokeStyle = i ? b : a; c.beginPath(); c.moveTo(x + i * 2.4, height); c.quadraticCurveTo(x + i * 4 - s, height - tall * 0.5, x + i * 4.6 + s, height - tall * (i ? 0.72 : 1)); c.stroke() }
    }
    function rim(c, w, h, r) { c.beginPath(); c.moveTo(r, 0.5); c.lineTo(w - r, 0.5); c.arc(w - r, h / 2, r, -Math.PI / 2, Math.PI / 2); c.lineTo(r, h - 0.5); c.arc(r, h / 2, r, Math.PI / 2, Math.PI * 1.5); c.closePath(); }
    onPaint: {
        const c = getContext("2d"), w = width, h = height, r = h / 2 - 0.5; c.reset();
        rim(c, w, h, r); c.save(); c.clip();
        let g = c.createLinearGradient(0, 0, 0, h); g.addColorStop(0, night ? A.tone(A.mix(sel, A.bg, 0.45), 0.55) : "#c0ffffff"); g.addColorStop(1, night ? A.tone(sky, 0.35) : "#40ffffff"); c.fillStyle = g; c.fillRect(0, 0, w, h);
        c.beginPath(); c.moveTo(0, h); for (let x = 0; x <= w + 4; x += 4) c.lineTo(x, surface(x)); c.lineTo(w, h); c.closePath();
        g = c.createLinearGradient(0, h * 0.2, 0, h); g.addColorStop(0, A.tone(A.mix(sky, A.white, night ? 0.1 : 0.35), night ? 0.65 : 0.75)); g.addColorStop(1, A.tone(night ? A.mix(sel, Qt.rgba(0, 0, 0, 1), 0.35) : sel, 0.9)); c.fillStyle = g; c.fill();
        c.save(); c.clip(); // light falling through the water
        for (let i = 0; i < 4; i++) { const x = ((i * 0.29 + 0.08) * w + Math.sin(t * 0.5 + i * 2) * 9); c.fillStyle = A.tone(A.white, 0.09 + 0.05 * Math.sin(t * 0.9 + i)); c.beginPath(); c.moveTo(x, 0); c.lineTo(x + 9, 0); c.lineTo(x - 5, h); c.lineTo(x - 20, h); c.closePath(); c.fill() }
        weed(c, w - 25, h * 0.62, "#5fd35a", "#2a9a4a"); if (w > 110) weed(c, 24, h * 0.44, "#7be06a", "#36a853");
        c.restore();
        for (const o of air) { const x = o.x * w + Math.sin(t * 2 + o.w); c.fillStyle = "#38ffffff"; c.strokeStyle = "#d0ffffff"; c.lineWidth = 0.7; c.beginPath(); c.arc(x, o.y, o.r, 0, 7); c.fill(); c.stroke() }
        for (let i = (w > 110 ? 3 : 1) - 1; i >= 0; i--) swim(c, fish[i]);
        c.strokeStyle = A.tone(A.white, 0.85); c.lineWidth = 1; c.beginPath(); for (let x = 0; x <= w + 4; x += 4) x ? c.lineTo(x, surface(x)) : c.moveTo(x, surface(x)); c.stroke();
        g = c.createLinearGradient(0, 1, 0, h * 0.46); g.addColorStop(0, night ? "#38ffffff" : "#90ffffff"); g.addColorStop(1, "#08ffffff"); c.fillStyle = g; // the glass in front
        c.beginPath(); c.moveTo(r * 0.8, 1.5); c.lineTo(w - r * 0.8, 1.5); c.quadraticCurveTo(w - 3, h * 0.36, w - r, h * 0.42); c.quadraticCurveTo(w / 2, h * 0.5, r, h * 0.42); c.quadraticCurveTo(3, h * 0.36, r * 0.8, 1.5); c.fill();
        c.restore();
        c.strokeStyle = night ? A.tone(sky, 0.55) : A.tone(A.mix(sel, A.ink, 0.35), 0.55); c.lineWidth = 1; rim(c, w, h, r); c.stroke();
    }
}
