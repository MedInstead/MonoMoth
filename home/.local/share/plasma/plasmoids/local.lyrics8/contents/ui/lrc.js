.pragma library
// Turns a lyrics tag into { synced, lines: [{ t (seconds), text, head }] }
function parse(raw) {
    const rows = String(raw || "").replace(/\r\n?/g, "\n").replace(/^\uFEFF/, "").split("\n");
    const stamp = /\[(\d+):(\d{1,2})(?:[.:](\d{1,3}))?\]/g;
    let offset = 0, timed = [], plain = [];
    for (const row of rows) {
        const o = /^\s*\[offset:\s*([+-]?\d+)\s*\]/i.exec(row);
        if (o) { offset = Number(o[1]) / 1000; continue }
        if (/^\s*\[(ar|al|ti|au|by|re|ve|length|id|la|tool|#)\s*:.*\]\s*$/i.test(row)) continue;
        const lead = /^\s*((?:\[\d+:\d{1,2}(?:[.:]\d{1,3})?\]\s*)+)/.exec(row);
        const text = row.replace(stamp, "").replace(/<\d+:\d{1,2}(?:[.:]\d{1,3})?>/g, "").replace(/\s+/g, " ").trim();
        if (lead) lead[1].replace(stamp, (all, m, s, f) => { timed.push({ t: Number(m) * 60 + Number(s) + (f ? Number("0." + f) : 0), text: text, head: false }); return "" });
        plain.push({ t: -1, text: text, head: /^\[[^\]]+\]:?$/.test(text) });
    }
    if (timed.length > 2 && timed.some(l => l.t > 0)) {
        timed.forEach(l => l.t = Math.max(0, l.t - offset));
        timed = timed.map((l, i) => [l, i]).sort((a, b) => a[0].t - b[0].t || a[1] - b[1]).map(x => x[0]);
        while (timed.length && !timed[timed.length - 1].text) timed.pop();
        return { synced: true, lines: timed };
    }
    const out = plain.filter((l, i) => l.text || (i > 0 && plain[i - 1].text)); // single blank lines only
    while (out.length && !out[0].text) out.shift();
    while (out.length && !out[out.length - 1].text) out.pop();
    return { synced: false, lines: out };
}
function at(lines, s) { let a = 0, b = lines.length; while (a < b) { const m = (a + b) >> 1; if (lines[m].t <= s) a = m + 1; else b = m } return a - 1 }
