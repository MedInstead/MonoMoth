// An aquarium of letters.
//   aquarium                          fills the terminal: fish follow the mouse, a click feeds them, any key leaves
//   aquarium --still W H              prints one picture
//   aquarium SHELL WINDOW COLUMNS FILE DIR W H ROW COLUMN
//                                     for the greeting: writes pictures to FILE and sends USR1 to the shell, which prints them
// Build: cc -O2 -o aquarium aquarium.c $(pkg-config --cflags --libs libsystemd) -lm
#include <fcntl.h>
#include <math.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>
#include <systemd/sd-bus.h>
#define MAXW 400
#define MAXH 120
#define FISH 40
static volatile sig_atomic_t quit, resized = 1;
static void on_term(int s) { (void)s; quit = 1; }
static void on_size(int s) { (void)s; resized = 1; }
static long now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000L + t.tv_nsec / 1000000; }
static float rnd(void) { return rand() / (RAND_MAX + 1.0f); }

// ---- colors. The water uses the terminal's own, so it follows the look; only orange and blue are fixed
enum { NONE, WATER, FOAM, GLASS, WEED, WEED2, SAND, SHELL, ORANGE, WHITE, YELLOW, BLUE, PINK, CYAN, RED, DIM, INK };
static const char *PAINT[] = { "0", "34", "1;96", "90", "32", "1;32", "33", "38;5;216", "1;38;5;208", "1", "1;33", "1;38;5;33", "1;35", "36", "1;31", "90", "1" };
static const char KEY[] = " wfgvVsSoWyBpcrdi";
// ---- pictures: letters and, below, the color of each. All look to the right; the mirror image is made here
typedef struct { int w, h, tall; const char *art[7], *ink[7]; } Kind;
static const Kind KINDS[] = {
    { 10, 3, 1, { "|\\ .-=-._ ", "| X |||| °>", "|/ `-=-'  " }, { "oo oooooo ", "o o WWoo Wo", "oo oooooo  " } },
    { 8, 1, 0, { "><(((°> " }, { "yyyyyWy " } },
    { 9, 3, 1, { "\\ .\"\"-.  ", " X  ))°)>", "/ `--'\"  " }, { "y BBBBB  ", " y  BBWBB", "y BBBBB  " } },
    { 5, 1, 0, { ">=>°>" }, { "crcWc" } },
    { 4, 1, 0, { "><°>" }, { "ooWo" } },
    { 3, 1, 0, { "><>" }, { "ccc" } },
    { 7, 1, 0, { ">-=))°>" }, { "pppppWp" } },
    { 20, 6, 2, { "       .·¸/`\\       ", "(`·.  .·`  ...¸`·.  ", " }   `¸ | |  | | (° ·", " }  .·. | |  | |  _.-", "(.·`  `·.¸__¸¸.·`   ", "         `\\/`       " }, { "       oooooo       ", "ooooooooooooooooooo ", " o   oo W W  W W iW o", " o  ooo W W  W W  ooo", "ooooooooooooooooo   ", "         oooo       " } },
};
typedef struct { int kind, dir, hop; float x, y, vx, vy, want, pace; } Swimmer;
typedef struct { float x, y, v; int on; } Speck;
static struct { char c[4]; unsigned char ink; } cell[MAXH][MAXW];
static Swimmer fish[FISH]; static int fishes, W, H, box; static Speck air[90], food[40]; static float T; static int px = -1, py = -1; static long seen; static float crab = 8, crabto = 20;
static int step_utf(const char *s) { unsigned char c = *s; return c < 0x80 ? 1 : c < 0xe0 ? 2 : c < 0xf0 ? 3 : 4; }
static void put(int x, int y, const char *s, int n, int ink) { if (x < box || y < 0 || x >= W - box || y >= H || n > 3) return; memcpy(cell[y][x].c, s, n); cell[y][x].c[n] = 0; cell[y][x].ink = ink; }
static void text(int x, int y, const char *s, int ink) { for (; *s; x++) { int n = step_utf(s); if (*s != ' ') put(x, y, s, n, ink); s += n; } }
static const char *mirror(const char *s, int n) {
    if (n == 1) { const char *a = "/\\<>()[]{}`'", *b = "\\/><)(][}{'`", *p = strchr(a, *s); return p && *p ? b + (p - a) : s; }
    if (!strncmp(s, "´", 2)) return "`"; return s;
}
static void draw(const Swimmer *f) {
    const Kind *k = &KINDS[f->kind]; int left = lroundf(f->x) - k->w / 2, top = lroundf(f->y) - k->h / 2;
    for (int r = 0; r < k->h; r++) {
        const char *s = k->art[r]; int len = 0; for (const char *p = s; *p; p += step_utf(p)) len++;
        for (int i = 0; *s; i++) {
            int n = step_utf(s); char c = i < (int)strlen(k->ink[r]) ? k->ink[r][i] : ' ';
            if (*s != ' ' || c != ' ') {
                int ink = strchr(KEY, c) ? (int)(strchr(KEY, c) - KEY) : WHITE; const char *g = f->dir > 0 ? s : mirror(s, n);
                if (*s != ' ') { int beat = i == 0 && k->h == 1 && ((int)(f->x * 1.6f) & 1); put(f->dir > 0 ? left + i : left + (k->w > len ? k->w : len) - 1 - i, top + r, beat ? (f->dir > 0 ? "}" : "{") : g, beat ? 1 : step_utf(g), ink); }
            }
            s += n;
        }
    }
}
static int surface(void) { return box ? 1 : H > 20 ? 3 : 2; }
static void fill(void) {
    static const int small[] = { 0, 1, 3, 4, 6 }, large[] = { 7, 0, 1, 2, 3, 4, 6, 5, 0, 1, 2, 5, 3, 4, 6, 5 };
    fishes = box ? (W > 34 ? 5 : 4) : W * H / 260 + 3; if (fishes > FISH) fishes = FISH;
    for (int i = 0; i < fishes; i++) { int d = rnd() < 0.5f ? -1 : 1; fish[i] = (Swimmer){ box ? small[i % 5] : large[i % 16], d, 0, box ? 6 + (i + 0.5f) * (W - 12) / fishes : rnd() * W, 0, d * 0.4f, 0, (i * 0.37f + 0.1f) - (int)(i * 0.37f + 0.1f), 0.7f + rnd() * 0.6f }; if (H < 22 && fish[i].kind == 7) fish[i].kind = 0; fish[i].y = surface() + 2 + fish[i].want * (H - surface() - 5); }
}
static void bubble(float x, float y) { for (int i = 0; i < 90; i++) if (!air[i].on) { air[i] = (Speck){ x, y, 0.12f + rnd() * 0.16f, 1 }; return; } }
static void feed(float x, float y) { for (int i = 0; i < 40; i++) if (!food[i].on) { food[i] = (Speck){ x, y, 0.13f, 1 }; return; } }
static void swim(void) {
    T += 0.1f; int top = surface() + 1, low = H - 3, here = px >= 0 && now() - seen < 6000;
    for (int i = 0; i < fishes; i++) {
        Swimmer *f = &fish[i]; const Kind *k = &KINDS[f->kind]; float t0 = top + k->h / 2 + 0.2f, t1 = low - (k->h - 1) / 2; if (t1 < t0) t1 = t0;
        float gx = f->x + f->dir * 30, gy = t0 + f->want * (t1 - t0) + sinf(T * 0.5f + i) * 0.7f, v = 0.34f, best = 34; Speck *bite = NULL;
        for (int j = 0; j < 40; j++) if (food[j].on) { float d = hypotf(food[j].x - f->x, (food[j].y - f->y) * 2); if (d < best) { best = d; bite = &food[j]; } }
        if (bite) { gx = bite->x; gy = bite->y; v = 1.15f; if (best < k->w / 2 + 1.5f) { bite->on = 0; bubble(f->x, f->y - 1); } }
        else if (here) { float a = i * 2.3f + T * 0.25f; gx = px + cosf(a) * (6 + i % 4 * 3); gy = py + sinf(a) * (1.4f + i % 3); v = 0.8f; }
        float dx = gx - f->x, dy = (gy - f->y) * 2, d = hypotf(dx, dy); if (d < 0.1f) d = 0.1f; float near = d < 5 ? d / 5 : 1;
        f->vx += (dx / d * v * f->pace * near - f->vx) * 0.22f; f->vy += (dy / d * v * 0.32f * near - f->vy) * 0.22f;
        for (int j = 0; j < fishes; j++) if (j != i) { float x = f->x - fish[j].x, y = f->y - fish[j].y; if (fabsf(x) < (k->w + KINDS[fish[j].kind].w) * 0.42f && fabsf(y) < (k->h + KINDS[fish[j].kind].h) * 0.5f) { f->vy += (y == 0 ? (i > j ? 1 : -1) : y > 0 ? 1 : -1) * 0.045f; } }
        f->x += f->vx; f->y += f->vy; if (f->y < t0) f->y = t0; if (f->y > t1) f->y = t1;
        if (box) {
            float l = 1.6f + k->w / 2, e = W - 1.6f - k->w + k->w / 2;
            if (f->x <= l) { f->x = l; if (f->vx < 0) f->vx = 0; if (!bite && !here && f->dir < 0) { f->dir = 1; f->hop = 5; f->want = rnd(); } }
            if (f->x >= e) { f->x = e; if (f->vx > 0) f->vx = 0; if (!bite && !here && f->dir > 0) { f->dir = -1; f->hop = 5; f->want = rnd(); } }
        }
        if (f->hop > 0) f->hop--; else if (fabsf(f->vx) > 0.12f && (f->vx > 0) != (f->dir > 0)) { f->dir = -f->dir; f->hop = 5; }
        if (f->x < -k->w && f->vx < 0) { f->dir = 1; f->want = rnd(); f->vx = 0.2f; } if (f->x > W + k->w && f->vx > 0) { f->dir = -1; f->want = rnd(); f->vx = -0.2f; }
        if (rnd() < 0.004f) f->want = rnd();
        if (rnd() < 0.006f) bubble(f->x + f->dir * k->w / 2, f->y - 1);
    }
    for (int i = 0; i < 90; i++) if (air[i].on) { air[i].y -= air[i].v; air[i].x += sinf(T * 2 + i) * 0.12f; if (air[i].y <= surface() + 0.5f) air[i].on = 0; }
    for (int i = 0; i < 40; i++) if (food[i].on) { food[i].y += food[i].y > surface() ? food[i].v : 0.6f; if (food[i].y > H - 2) food[i].on = 0; }
    if (rnd() < 0.05f) bubble(W * 0.72f, H - 3);
    if (fabsf(crab - crabto) < 1) { if (rnd() < 0.02f) crabto = 4 + rnd() * (W - 14); } else crab += crab < crabto ? 0.22f : -0.22f;
}
static void plant(int x, int tall, int s) { for (int i = 0; i < tall; i++) { int bend = sinf(T * 0.9f + i * 0.6f + s) > 0; put(x + (bend ? 1 : 0), H - 2 - i, (i + bend) & 1 ? ")" : "(", 1, i > tall - 3 ? WEED2 : WEED); } }
static void paint(void) {
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { strcpy(cell[y][x].c, " "); cell[y][x].ink = NONE; }
    int s = surface(); static const char *wave[] = { "~", "~", "-", "~", "^", "~", "-", "." };
    for (int x = 0; x < W; x++) { float a = sinf(x * 0.45f + T * 0.9f) + sinf(x * 0.21f - T * 0.6f); put(x, s, wave[((int)((a + 2) * 2)) & 7], 1, a > 0.9f ? FOAM : WATER); if (!box && a > 1.1f) put(x, s - 1, "_", 1, WATER); }
    if (!box) for (int y = s + 1; y < H - 2; y++) for (int x = 0; x < W; x++) if ((x * 7 + y * 13 + (int)(T * 0.8f)) % 61 == 0) put(x, y, "·", 2, DIM);
    for (int x = 0; x < W; x++) { static const char *g[] = { ".", ":", "░", ".", "▒", ":", ",", "░" }; int n = (x * 5 + x / 3) & 7; put(x, H - 1 - box, g[n], strlen(g[n]), SAND); if (!box) put(x, H - 2, (x * 3 + x / 7) % 5 ? "." : "_", 1, SAND); }
    if (box) { H--; plant(4, H > 12 ? 6 : 4, 0); plant(7, 4, 2); plant(W - 7, H > 12 ? 7 : 4, 4); H++; }
    else for (int i = 0; i < W / 17 + 1; i++) { plant(4 + i * 17, 4 + (i * 5) % (H > 30 ? 10 : 6), i * 2); plant(7 + i * 17, 3 + (i * 7) % 5, i * 2 + 1); }
    if (!box && W > 70 && H > 20) { int x = W * 2 / 3, y = H - 9; const char *c[] = { "    |>    ", "   _|_    ", "|>|   |>  ", "_|_|_|_|_ ", "| . _ . | ", "|  | |  | ", "|__|_|__| " }; for (int i = 0; i < 7; i++) text(x, y + i, c[i], i < 3 ? PINK : GLASS); }
    for (int i = 0; i < 90; i++) if (air[i].on) { float up = (H - air[i].y) / H; const char *g = up < 0.35f ? "." : up < 0.65f ? "o" : i % 3 ? "°" : "O"; put(lroundf(air[i].x), lroundf(air[i].y), g, strlen(g), CYAN); }
    for (int i = 0; i < 40; i++) if (food[i].on) put(lroundf(food[i].x), lroundf(food[i].y), "*", 1, YELLOW);
    int c = lroundf(crab), step = ((int)(T * 5)) & 1; text(c, H - 2, fabsf(crab - crabto) < 1 || step ? "V(°,,°)V" : "v(°,,°)v", RED);
    for (int i = fishes - 1; i >= 0; i--) draw(&fish[i]);
    if (box) { int b = box; box = 0;
        for (int y = 0; y < H; y++) { const char *l = y == H - 1 ? "╰" : "│", *r = y == H - 1 ? "╯" : "│"; put(0, y, l, 3, GLASS); put(W - 1, y, r, 3, GLASS); } for (int x = 1; x < W - 1; x++) put(x, H - 1, "─", 3, GLASS); put(2, 3, "╱", 3, GLASS); put(1, 4, "╱", 3, GLASS); box = b; }
}
static char out[MAXW * MAXH * 8]; static size_t len;
static void add(const char *s) { size_t n = strlen(s); if (len + n < sizeof out) { memcpy(out + len, s, n); len += n; } }
static void render(int row, int col) { // row and column 0: plain lines
    char b[48]; len = 0;
    for (int y = 0; y < H; y++) {
        int ink = -1; if (row) { snprintf(b, sizeof b, "\x1b[%d;%dH", row + y, col); add(b); }
        for (int x = 0; x < W; x++) { if (cell[y][x].ink != ink) { ink = cell[y][x].ink; snprintf(b, sizeof b, "\x1b[0;%sm", PAINT[ink]); add(b); } add(cell[y][x].c); }
        add("\x1b[0m"); if (!row) add("\n");
    }
}
static void clamp(int w, int h) { W = w < 24 ? 24 : w > MAXW ? MAXW : w; H = h < 10 ? 10 : h > MAXH ? MAXH : h; }

// ---- the greeting
static int on_look(sd_bus_message *m, void *u, sd_bus_error *e) {
    (void)e; const char *s; int x, y, *at = u; if (sd_bus_message_read(m, "s", &s) >= 0 && sscanf(s, "%d %d", &x, &y) == 2) { x -= at[1] - 1; y -= at[0] - 1; if (x >= -6 && x < W + 6 && y >= 0 && y < H + 1) { px = x; py = y; seen = now(); } else px = -1; }
    return sd_bus_reply_method_return(m, "");
}
static const sd_bus_vtable table[] = { SD_BUS_VTABLE_START(0), SD_BUS_METHOD("Look", "s", "", on_look, SD_BUS_VTABLE_UNPRIVILEGED), SD_BUS_VTABLE_END };
static int listens(int pid) { // an unhandled USR1 would end the shell
    char p[64], b[256]; snprintf(p, sizeof p, "/proc/%d/status", pid); FILE *f = fopen(p, "re"); unsigned long long c = 0; if (!f) return 0;
    while (fgets(b, sizeof b, f)) if (sscanf(b, "SigCgt: %llx", &c) == 1) break;
    fclose(f); return (c >> (SIGUSR1 - 1)) & 1;
}
static int start_script(sd_bus *bus, const char *dir, const char *js, const char *name, int pid, int cols) {
    char in[4096], src[8192]; const char *me; snprintf(in, sizeof in, "%s/tank.js", dir); FILE *f = fopen(in, "re"); if (!f || sd_bus_get_unique_name(bus, &me) < 0) { if (f) fclose(f); return 0; }
    src[fread(src, 1, sizeof src - 1, f)] = 0; fclose(f); int fd = open(js, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW | O_CLOEXEC, 0600); if (fd < 0) return 0; f = fdopen(fd, "w");
    for (char *p = src; *p; ) { if (!strncmp(p, "@PID@", 5)) { fprintf(f, "%d", pid); p += 5; } else if (!strncmp(p, "@COLS@", 6)) { fprintf(f, "%d", cols); p += 6; } else if (!strncmp(p, "@BUS@", 5)) { fputs(me, f); p += 5; } else fputc(*p++, f); }
    fclose(f); sd_bus_message *m = NULL; int id = -1;
    if (sd_bus_call_method(bus, "org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript", NULL, &m, "ss", js, name) < 0) return 0;
    sd_bus_message_read(m, "i", &id); sd_bus_message_unref(m); if (id < 0) return 0; char path[64]; snprintf(path, sizeof path, "/Scripting/Script%d", id);
    return sd_bus_call_method_async(bus, NULL, "org.kde.KWin", path, "org.kde.kwin.Script", "run", NULL, NULL, "") >= 0;
}
static int greet(char **a) {
    int shell = atoi(a[1]), win = atoi(a[2]), cols = atoi(a[3]), at[2] = { atoi(a[8]), atoi(a[9]) }; char js[4096], tmp[4096], name[64]; if (shell < 2 || win < 2 || cols < 10 || at[0] < 1 || at[1] < 1) return 2;
    box = 1; clamp(atoi(a[6]), atoi(a[7])); fill(); for (int i = 0; i < 120; i++) swim();
    snprintf(js, sizeof js, "%s.js", a[4]); snprintf(tmp, sizeof tmp, "%s.new", a[4]); snprintf(name, sizeof name, "aero-tank-%d", getpid());
    sd_bus *bus = NULL; int script = 0; usleep(350000); // let the window appear and the greeting finish
    if (!quit && sd_bus_open_user(&bus) >= 0 && sd_bus_add_object_vtable(bus, NULL, "/tank", "local.aero.Tank", table, at) >= 0) script = start_script(bus, a[5], js, name, win, cols);
    long end = now() + 900000, next = now();
    while (!quit && now() < end) {
        swim(); paint(); render(at[0], at[1]);
        int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW | O_CLOEXEC, 0600); if (fd < 0) break; int ok = write(fd, out, len) == (ssize_t)len; close(fd);
        if (!ok || rename(tmp, a[4]) || !listens(shell) || kill(shell, SIGUSR1)) break;
        next += 110; if (next < now()) next = now() + 110;
        while (!quit) { long w = next - now(); if (w <= 0) break; if (!bus) { usleep(w * 1000); continue; } int k; while ((k = sd_bus_process(bus, NULL)) > 0) {}
            if (k < 0) { sd_bus_unref(bus); bus = NULL; continue; } sd_bus_wait(bus, w * 1000); }
    }
    if (bus) { if (script) sd_bus_call_method(bus, "org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "unloadScript", NULL, NULL, "s", name); sd_bus_flush_close_unref(bus); }
    unlink(js); unlink(tmp); unlink(a[4]); return 0;
}
// ---- the whole terminal
static int whole(void) {
    struct termios old, raw; if (!isatty(0) || !isatty(1) || tcgetattr(0, &old)) { fputs("aquarium: needs a terminal\n", stderr); return 1; }
    raw = old; raw.c_lflag &= ~(ICANON | ECHO); raw.c_cc[VMIN] = 0; raw.c_cc[VTIME] = 0; tcsetattr(0, TCSANOW, &raw);
    struct sigaction sz = { .sa_handler = on_size }; sigaction(SIGWINCH, &sz, NULL);
    fputs("\x1b[?1049h\x1b[?25l\x1b[?1003h\x1b[?1006h", stdout); fflush(stdout);
    while (!quit) {
        if (resized) { struct winsize ws; resized = 0; if (ioctl(1, TIOCGWINSZ, &ws) || !ws.ws_col) ws.ws_col = 80, ws.ws_row = 24; clamp(ws.ws_col, ws.ws_row); if (ws.ws_col < W || ws.ws_row < H) { quit = 1; break; } fill(); fputs("\x1b[2J", stdout); fflush(stdout); }
        swim(); paint(); render(1, 1); for (size_t o = 0; o < len; ) { ssize_t n = write(1, out + o, len - o); if (n <= 0) break; o += n; }
        struct pollfd p = { 0, POLLIN, 0 }; long until = now() + 80;
        for (long w; !quit && (w = until - now()) > 0; ) {
            if (poll(&p, 1, w) <= 0) continue; char b[512]; ssize_t n = read(0, b, sizeof b - 1); if (n <= 0) { quit = 1; break; } b[n] = 0;
            for (char *s = b; *s; ) { int k, x, y, used = 0; char up; if (sscanf(s, "\x1b[<%d;%d;%d%c%n", &k, &x, &y, &up, &used) == 4 && used) { px = x - 1; py = y - 1; seen = now(); if (up == 'M' && !(k & 32) && k < 3) for (int i = 0; i < 4; i++) feed(px + rnd() * 6 - 3, py + rnd() * 2); s += used; } else { quit = 1; break; } }
        }
    }
    fputs("\x1b[?1006l\x1b[?1003l\x1b[?25h\x1b[?1049l", stdout); fflush(stdout); tcflush(0, TCIFLUSH); tcsetattr(0, TCSANOW, &old); return 0;
}
int main(int n, char **a) {
    struct sigaction sa = { .sa_handler = on_term }; sigaction(SIGTERM, &sa, NULL); sigaction(SIGHUP, &sa, NULL); sigaction(SIGINT, &sa, NULL); srand(getpid() ^ time(NULL));
    if (n == 1) return whole();
    if (n == 4 && !strcmp(a[1], "--still")) { box = 1; clamp(atoi(a[2]), atoi(a[3])); fill(); for (int i = 0; i < 200; i++) swim(); paint(); render(0, 0); fwrite(out, 1, len, stdout); return 0; }
    if (n == 10) return greet(a);
    fputs("usage: aquarium | aquarium --still WIDTH HEIGHT\n", stderr); return 2;
}
