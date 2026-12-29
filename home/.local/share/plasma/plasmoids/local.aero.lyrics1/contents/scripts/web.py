"""Lyrics for YouTube videos: the video's own captions, else LRCLIB (lrclib.net). Answers are kept in ~/.cache/hud-lyrics."""
import difflib, hashlib, html, json, os, re, shutil, subprocess, sys, time, unicodedata, urllib.parse, urllib.request
from statistics import median
DIR = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "hud-lyrics")
def norm(s): return " ".join(re.findall(r"\w+", unicodedata.normalize("NFKD", html.unescape(s or "")).casefold().replace("'", "").replace("’", "")))
def like(a, b): return difflib.SequenceMatcher(None, norm(a), norm(b)).ratio()

def video(url):
    """(is this YouTube?, video id if the address has one). Google's result pages play YouTube videos too."""
    u = urllib.parse.urlsplit(url); host = (u.hostname or "").removeprefix("www.").removeprefix("m.")
    if u.scheme not in ("http", "https"): return False, ""
    if host == "youtu.be": vid = u.path[1:]
    elif host in ("youtube.com", "music.youtube.com", "youtube-nocookie.com"):
        p = re.match(r"/(?:shorts|embed|live)/([\w-]{11})", u.path); vid = p[1] if p else (urllib.parse.parse_qs(u.query).get("v") or [""])[0]
    else: return bool(re.fullmatch(r"google(\.[a-z]{2,3}){1,2}", host) and u.path == "/search"), ""
    return True, vid if re.fullmatch(r"[\w-]{11}", vid) else ""
def slot(vid, title, artist, length): return os.path.join(DIR, hashlib.sha256("\n".join([vid, title, artist, "" if vid else str(round(length))]).encode()).hexdigest()[:32] + ".json")
def saved(path):
    try:
        d = json.load(open(path, encoding="utf-8"))
        return d if d["lyrics"] or time.time() - os.path.getmtime(path) < 86400 else None  # look again a day after finding nothing
    except (OSError, ValueError, KeyError): return None

def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "hud-lyrics/8"}), timeout=12) as r: return json.loads(r.read(8_000_000))
def ytdlp(*a):
    js = ["--js-runtimes", "node"] if shutil.which("node") and not shutil.which("deno") else []
    return subprocess.run(["yt-dlp", "--ignore-config", "--no-warnings", "--no-playlist", "--socket-timeout", "10", *js, *a], capture_output=True, stdin=subprocess.DEVNULL, timeout=45).stdout.decode("utf-8", "replace")
def info(vid):
    for client in ("player_client=android_vr;", ""):  # the first is quicker; the second is what yt-dlp normally does
        try: d = json.loads(ytdlp("--skip-download", "--ignore-no-formats-error", "--extractor-args", "youtube:" + client + "skip=hls,dash,translated_subs", "-J", "https://www.youtube.com/watch?v=" + vid))
        except ValueError: continue
        if d and d.get("duration"): return d
    return None
def find(title, length):
    """The id of the video with this title and length."""
    for row in ytdlp("--flat-playlist", "--print", "%(id)s\t%(duration)s\t%(title)s", "ytsearch8:" + title).splitlines():
        vid, dur, name = (row.split("\t", 2) + ["", ""])[:3]
        if norm(name) == norm(title) and re.fullmatch(r"[\d.]+", dur) and abs(float(dur) - length) <= 2: return vid
    return ""

def stamp(t): t = max(0, t); return "[%02d:%05.2f]" % (t // 60, t % 60)
def tidy(s): return re.sub(r"\s+", " ", re.sub(r"[♪♫🎵🎶]+|^\s*[\[(][^\])]*[\])]\s*$", " ", html.unescape(s))).strip(" -\u200b")
def track(tracks, lang):
    base = lang.split("-")[0]
    names = [k for k in tracks if k == lang] + [k for k in tracks if k.split("-")[0] == base]
    return next((f["url"] for k in names for f in tracks[k] if f.get("ext") == "json3"), "")
def captions(d, lang):
    """Captions written by a person, in the language of the video, as timed lyrics."""
    url = track({k: v for k, v in (d.get("subtitles") or {}).items() if k != "live_chat"}, lang)
    if not url: return ""
    out, end = [], 0
    for e in get(url).get("events", []):
        text = tidy("".join(s.get("utf8", "") for s in e.get("segs", []))); t = e.get("tStartMs", 0) / 1000
        if not text: continue
        if out and t - end > 4: out.append(stamp(end))  # a pause in the singing
        out.append(stamp(t) + text); end = max(end, t + e.get("dDurationMs", 0) / 1000)
    return "\n".join(out) if len(out) >= 6 else ""
def heard(d, lang):
    """[(word, second)] as YouTube's speech recognition heard them."""
    url = track({k: v for k, v in (d.get("automatic_captions") or {}).items() if k == lang + "-orig" or k == lang}, lang)
    return [(w, (e.get("tStartMs", 0) + s.get("tOffsetMs", 0)) / 1000) for e in (get(url).get("events", []) if url else []) for s in e.get("segs") or [] for w in norm(s.get("utf8", "")).split()]
def align(lrc, words):
    """Moves each line to where it is sung in this video. Empty if the two do not clearly belong together."""
    lines = [(int(m[1]) * 60 + float(m[2]), m[3].strip()) for m in re.finditer(r"^\s*\[(\d+):(\d+(?:\.\d+)?)\](.*)$", lrc, re.M)]
    mine = [(w, i, k) for i, (_, x) in enumerate(lines) for k, w in enumerate(norm(x).split())]
    if not mine or not words: return ""
    shift = {}
    for b in difflib.SequenceMatcher(None, [m[0] for m in mine], [w[0] for w in words], autojunk=False).get_matching_blocks():
        if b.size < 2: continue
        for n in range(b.size):
            _, i, k = mine[b.a + n]
            if k <= 1: shift.setdefault(i, words[b.b + n][1] - lines[i][0] - 0.25 * k)
    def near(i, n, but=None): return median(shift[j] for j in sorted((j for j in shift if j != but), key=lambda j: abs(j - i))[:n])
    for _ in range(3):  # a repeated chorus can be matched to the wrong place: drop lines that disagree with those around them
        odd = [j for j in shift if len(shift) > 4 and abs(shift[j] - near(j, 8, j)) > 1.5]
        for j in odd: del shift[j]
        if not odd: break
    if len(shift) < max(4, sum(1 for l in lines if l[1]) * 0.25): return ""
    out, last = [], 0
    for i, (t, x) in enumerate(lines): last = max(last, t + near(i, 5)); out.append(stamp(last) + x)
    return "\n".join(out)

def song(title, channel):
    """Guesses for (artist, track) from a video title."""
    t = re.sub(r"[\[(【][^\])】]*(official|video|audio|lyric|visuali[sz]er|remaster|\bhd\b|\bhq\b|\b4k\b|\bmv\b|m/v|explicit|clip|live|color coded)[^\])】]*[\])】]", " ", html.unescape(title), flags=re.I)
    t = re.sub(r"\s+(official\s+)?(music|lyrics?|hd)?\s*(video|audio)\s*$", " ", t.split(" | ")[0], flags=re.I)
    t = re.sub(r"[\s(\[]+(feat|ft|featuring)\b\.?[^)\]]*[)\]]?", " ", t, flags=re.I)
    c = re.sub(r"\s*(vevo|- topic|official)\s*$", "", channel, flags=re.I)
    p = [x.strip(" \"'“”") for x in re.split(r"\s+[-–—]\s+|\s*:\s+", t, maxsplit=1)]
    return ([(p[0], p[1]), (p[1], p[0])] if len(p) == 2 else []) + [(c, t.strip(" \"'“”"))]
def lrclib(guesses, length, title, channel):
    where = norm(title + " " + channel); glued = where.replace(" ", "")
    for artist, name in guesses:
        if not norm(name) or not norm(artist): continue
        first = re.split(r"\s*(?:,|&|\bx\b|\band\b|\bfeat\b|\bft\b)\s*", artist, flags=re.I)[0] or artist
        rows = get("https://lrclib.net/api/search?" + urllib.parse.urlencode({"track_name": name, "artist_name": first}))
        good = [r for r in rows if like(re.sub(r"\s*[(\[].*", "", r["trackName"] or "") or r["trackName"], re.sub(r"\s*[(\[].*", "", name) or name) > 0.85
                and any(norm(a).replace(" ", "") in glued for a in re.split(r",|&|\bfeat\b|\bft\b|;", r["artistName"] or "") if norm(a)) and (r.get("syncedLyrics") or r.get("plainLyrics"))]
        if good: return sorted(good, key=lambda r: (abs((r.get("duration") or 0) - length) > 2, not r.get("syncedLyrics"), abs((r.get("duration") or 0) - length)))
    return []

def look(vid, title, artist, length):
    d = info(vid) if vid else None
    if d and like(d.get("title"), title) < 0.6 and abs((d.get("duration") or 0) - length) > 2: d = None  # the address is of another video
    if not d:
        vid = find(title, length); d = info(vid) if vid else None
    words = []
    if d:
        length = d.get("duration") or length
        lang = d.get("language") or next((k[:-5] for k in d.get("automatic_captions") or {} if k.endswith("-orig")), "") or "en"
        text = captions(d, lang)
        if text: return {"lyrics": text, "length": length, "from": "captions"}
        words = heard(d, lang)
    guesses = ([(d["artist"], d["track"])] if d and d.get("artist") and d.get("track") else []) + song(title, artist)
    if length > 1200: return {"lyrics": "", "length": length, "from": ""}
    rows = lrclib(guesses, length, title, artist)
    timed = next((r for r in rows if r.get("syncedLyrics")), None)
    if timed:
        moved = align(timed["syncedLyrics"], words)
        if moved: return {"lyrics": moved, "length": length, "from": "lrclib, aligned"}
        # the length alone proves little: only trust it for plain audio uploads, which are the same recording
        audio = re.search(r" - topic$", (d or {}).get("channel") or artist, re.I) or (d or {}).get("track") or re.search(r"\baudio\b", title, re.I)
        if audio and abs((timed.get("duration") or 0) - length) <= 2: return {"lyrics": timed["syncedLyrics"], "length": length, "from": "lrclib"}
    # another cut of the song and nothing to line it up with: show it to read, without wrong timing
    plain = next((r.get("plainLyrics") for r in rows if r.get("plainLyrics")), "") or (re.sub(r"\[[\d:.]+\]\s*", "", timed["syncedLyrics"]) if timed else "")
    return {"lyrics": plain, "length": length, "from": "lrclib, untimed" if plain else ""}

def learn(path, vid, title, artist, length):
    if saved(path): return
    found = look(vid, title, artist, length)  # an error (no internet) leaves nothing behind, so it is tried again
    os.makedirs(DIR, mode=0o700, exist_ok=True)
    with open(path + ".new", "w", encoding="utf-8") as f: json.dump(found, f, ensure_ascii=False)
    os.replace(path + ".new", path)
    for e in sorted((e for e in os.scandir(DIR) if e.name.endswith(".json")), key=lambda e: e.stat().st_mtime, reverse=True)[300:]: os.unlink(e.path)
