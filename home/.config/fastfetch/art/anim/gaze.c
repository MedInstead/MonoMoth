// Moves the terminal art. The skull: eyes follow the pointer (told by gaze.js in KWin), with blinks and chattering teeth in between.
// Usage: gaze SHELL_PID WINDOW_PID COLUMNS STATE_FILE SCRIPT_DIR [MOTH_FRAME:MS ...]
// Writes the frame numbers of skull and moth (0: no moth), then sends USR1 to the shell.
// Build: cc -O2 -o gaze gaze.c $(pkg-config --cflags --libs libsystemd)
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <systemd/sd-bus.h>
static volatile sig_atomic_t quit;
static void on_term(int s) { (void)s; quit = 1; }
static int l = 1, r = 1, v = 1, told, changed = 1;
static int on_look(sd_bus_message *m, void *u, sd_bus_error *e) {
    (void)u; (void)e; const char *s;
    if (sd_bus_message_read(m, "s", &s) >= 0 && strlen(s) == 3 && strspn(s, "012") == 3) { l = s[0] - '0'; r = s[1] - '0'; v = s[2] - '0'; told = changed = 1; }
    return sd_bus_reply_method_return(m, "");
}
static const sd_bus_vtable table[] = { SD_BUS_VTABLE_START(0), SD_BUS_METHOD("Look", "s", "", on_look, SD_BUS_VTABLE_UNPRIVILEGED), SD_BUS_VTABLE_END };
static long now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000L + t.tv_nsec / 1000000; }
static long some(int a, int b) { return a + rand() % (b - a + 1); }
static int listens(int pid) { // an unhandled USR1 would end the shell
    char p[64], b[256]; snprintf(p, sizeof p, "/proc/%d/status", pid);
    FILE *f = fopen(p, "re"); unsigned long long c = 0; if (!f) return 0;
    while (fgets(b, sizeof b, f)) if (sscanf(b, "SigCgt: %llx", &c) == 1) break;
    fclose(f); return (c >> (SIGUSR1 - 1)) & 1;
}
static int start_script(sd_bus *bus, const char *dir, const char *out, const char *name, int pid, int cols) {
    char in[4096], src[8192], *a; const char *me; snprintf(in, sizeof in, "%s/gaze.js", dir);
    FILE *f = fopen(in, "re"); if (!f || sd_bus_get_unique_name(bus, &me) < 0) { if (f) fclose(f); return 0; }
    src[fread(src, 1, sizeof src - 1, f)] = 0; fclose(f);
    int fd = open(out, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW | O_CLOEXEC, 0600); if (fd < 0) return 0;
    f = fdopen(fd, "w");
    for (char *p = src; *p; ) {
        if (!strncmp(p, "@PID@", 5)) { fprintf(f, "%d", pid); p += 5; } else if (!strncmp(p, "@COLS@", 6)) { fprintf(f, "%d", cols); p += 6; }
        else if (!strncmp(p, "@BUS@", 5)) { fputs(me, f); p += 5; } else fputc(*p++, f);
    }
    fclose(f);
    sd_bus_message *m = NULL; int id = -1; (void)a;
    if (sd_bus_call_method(bus, "org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript", NULL, &m, "ss", out, name) < 0) return 0;
    sd_bus_message_read(m, "i", &id); sd_bus_message_unref(m); if (id < 0) return 0;
    char path[64]; snprintf(path, sizeof path, "/Scripting/Script%d", id);
    return sd_bus_call_method_async(bus, NULL, "org.kde.KWin", path, "org.kde.kwin.Script", "run", NULL, NULL, "") >= 0;
}
int main(int n, char **a) {
    if (n < 6) return 2;
    int shell = atoi(a[1]), win = atoi(a[2]), cols = atoi(a[3]); char js[4096], name[64];
    if (shell < 2 || win < 2 || cols < 10) return 2;
    struct sigaction sa = { .sa_handler = on_term }; sigaction(SIGTERM, &sa, NULL); sigaction(SIGHUP, &sa, NULL); sigaction(SIGINT, &sa, NULL);
    srand(getpid() ^ time(NULL)); snprintf(js, sizeof js, "%s.js", a[4]); snprintf(name, sizeof name, "ash-gaze-%d", getpid());
    int fd = open(a[4], O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW | O_CLOEXEC, 0600); if (fd < 0) return 1;
    sd_bus *bus = NULL; int script = 0;
    usleep(400000); // let the window appear and the greeting finish
    if (!quit && sd_bus_open_user(&bus) >= 0 && sd_bus_add_object_vtable(bus, NULL, "/gaze", "local.ash.Gaze", table, NULL) >= 0) script = start_script(bus, a[5], js, name, win, cols);
    long end = now() + 900000, blink = now() + some(900, 1800), jaw = now() + some(1800, 3000), glance = now() + 800, open_until = 0; int bites = 0, shut = 0, sent = -1, step = -1, moth = 0; long flap = n > 6 ? now() : end + 1;
    while (!quit && now() < end) {
        long t = now();
        if (!told && t >= glance) { l = r = rand() % 3; v = some(0, 2); glance = t + some(500, 1100); } // pointer unknown: look around
        if (t >= blink) { shut = !shut; blink = t + (shut ? 90 : (rand() % 4 ? some(1100, 2600) : 110)); }
        if (t >= jaw) { if (!bites) bites = 2 * some(3, 5); bites--; open_until = bites % 2; jaw = t + (bites ? 70 : some(2200, 4500)); }
        if (t >= flap) { int ms = 1000; step = (step + 1) % (n - 6); sscanf(a[6 + step], "%d:%d", &moth, &ms); flap = t + (ms < 30 ? 30 : ms); }
        int frame = (open_until ? 27 : 0) + v * 9 + l * 3 + r + 1; if (shut) frame = open_until ? 56 : 55;
        if (frame * 100 + moth != sent) {
            char b[32]; snprintf(b, sizeof b, "%2d %d\n", frame, moth);
            if (pwrite(fd, b, 5, 0) != 5 || !listens(shell) || kill(shell, SIGUSR1)) break;
            sent = frame * 100 + moth; usleep(25000);
        } else if (!listens(shell)) break;
        changed = 0;
        long w = blink < jaw ? blink : jaw; if (flap < w) w = flap; if (!told && glance < w) w = glance; w -= now(); if (w > 1000) w = 1000; if (w < 0) w = 0;
        if (bus) { int k; while ((k = sd_bus_process(bus, NULL)) > 0); if (k < 0) { sd_bus_unref(bus); bus = NULL; } }
        if (bus && !changed && !quit) sd_bus_wait(bus, w * 1000); else if (!bus) usleep(w * 1000);
        if (bus) while (sd_bus_process(bus, NULL) > 0);
    }
    if (bus) { if (script) sd_bus_call_method(bus, "org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "unloadScript", NULL, NULL, "s", name); sd_bus_flush_close_unref(bus); }
    unlink(js); unlink(a[4]); return 0;
}
