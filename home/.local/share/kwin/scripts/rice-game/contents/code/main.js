// Tells systemd when a fullscreen game appears or leaves; ~/.local/share/rice/game.py does the rest.
// Any fullscreen window counts, except programs that are often fullscreen without being a game:
const other = /^(steam|steamwebhelper|plasmashell|krunner|kwin.*|ksplash.*|spectacle|konsole|yakuake|kitty|alacritty|foot|cool-retro-term|dolphin|kate|kwrite|okular|gwenview|code|code-oss|vscodium|zen|zen-browser|firefox|librewolf|chromium|google-chrome|brave-browser|vivaldi.*|opera|microsoft-edge|discord|vesktop|spotify|mpv|vlc|haruna|dragonplayer|totem|celluloid|smplayer|kodi|obs|com\.obsproject\.studio|libreoffice.*|soffice.*|gimp.*|krita|blender|mothtune|virt-manager|virt-viewer|remote-viewer|virtualboxvm|krdc|quickshell)$/i;
function game(w) {
    if (!w.normalWindow || !w.fullScreen || w.minimized) return false;
    const c = String(w.resourceClass).replace(/^org\.kde\./, "");
    return c !== "" && !other.test(c);
}
let told = false;
const wait = new QTimer(); // games flicker between window and fullscreen while they start
wait.interval = 1000; wait.singleShot = true;
wait.timeout.connect(() => {
    const now = workspace.stackingOrder.some(game);
    if (now === told) return;
    told = now;
    callDBus("org.freedesktop.systemd1", "/org/freedesktop/systemd1", "org.freedesktop.systemd1.Manager", "StartUnit", "rice-game-event@" + (now ? "start" : "stop") + ".service", "replace");
});
function watch(w) {
    if (!w.normalWindow) return;
    w.fullScreenChanged.connect(() => wait.start());
    w.minimizedChanged.connect(() => wait.start());
    if (w.fullScreen) wait.start();
}
workspace.stackingOrder.forEach(watch);
workspace.windowAdded.connect(watch);
workspace.windowRemoved.connect(() => { if (told) wait.start() });
