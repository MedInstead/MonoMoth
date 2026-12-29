#!/bin/bash
# Rebuilds this desktop on an Arch-based system (CachyOS, Arch, EndeavourOS) with KDE Plasma 6.
#   ./install.sh              everything
#   ./install.sh files apps   only those steps: packages files build system apps
#   THEME=aero ./install.sh   start with Frutiger Aero instead of MonoMoth
# Run it as your normal user. Files it replaces are kept in ~/.local/share/rice-backup/<date>.
set -uo pipefail
cd "$(dirname "$(readlink -f "$0")")" || exit 1
[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not with sudo."; exit 1; }
B=$HOME/.local/share/rice-backup/$(date +%F-%H%M%S); problems=()
say() { printf '\n\e[1m== %s\e[0m\n' "$1"; }
bad() { problems+=("$1"); echo "  !! $1"; }

packages() {
    say "Packages"
    command -v pacman >/dev/null || { bad "This needs pacman (Arch, CachyOS...). Install the programs in packages.txt yourself."; return; }
    local want=() miss=() p h
    for p in $(grep -hv '^#' packages.txt); do
        if pacman -Si "$p" >/dev/null 2>&1 || pacman -Sg "$p" >/dev/null 2>&1; then want+=("$p"); else miss+=("$p"); fi
    done
    pacman -Si cachyos-fish-config >/dev/null 2>&1 && want+=(cachyos-fish-config)
    sudo pacman -Syu --needed --noconfirm "${want[@]}" || bad "Some packages did not install."
    for p in $(cat packages-aur.txt); do
        pacman -Qq "$p" >/dev/null 2>&1 && continue
        if pacman -Si "$p" >/dev/null 2>&1; then sudo pacman -S --needed --noconfirm "$p" || bad "$p did not install."; continue; fi
        h=$(command -v paru || command -v yay)
        if [ -n "$h" ]; then "$h" -S --needed --noconfirm "$p" || bad "$p did not install."
        else d=$(mktemp -d); git clone -q "https://aur.archlinux.org/$p.git" "$d" && (cd "$d" && makepkg -si --noconfirm) || bad "$p did not install."; rm -rf "$d"; fi
    done
    [ ${#miss[@]} = 0 ] || bad "Not in your repositories: ${miss[*]}"
}

files() {
    say "Your files"
    # Plasma writes its settings when it stops, so it has to stop first or it would overwrite these
    if [ -z "${RICE_TEST:-}" ]; then systemctl --user stop plasma-plasmashell plasma-kactivitymanagerd 2>/dev/null; sleep 1; fi
    mkdir -p "$B"
    local t; t=$(mktemp -d); rsync -a home/ "$t/"
    grep -rlIZ --exclude-dir=icons '@HOME@' "$t" | xargs -0r sed -i "s|@HOME@|$HOME|g"
    rsync -a --backup --backup-dir="$B" "$t/" "$HOME/" || bad "Some files could not be copied."
    rm -rf "$t"
    python3 "$HOME/.local/share/rice/rice.py" lay ${THEME:-} || bad "The theme was not put in place."
    ln -sfn "$([ "$(cat "$HOME/.local/share/rice/current")" = aero ] && echo local.aero || echo local.halo)" "$HOME/.local/share/plasma/shells/local.rice.lock" # the lock screen
    fc-cache "$HOME/.local/share/fonts" 2>/dev/null
    mkdir -p "$HOME/.icons" # KDE looks for mouse pointers here
    for c in Gothic-Sigil Bone-White Bibata-Modern-Ice Aero-Glass; do [ -e "$HOME/.icons/$c" ] || ln -s "$HOME/.local/share/icons/$c" "$HOME/.icons/"; done
    [ -f /usr/share/cachyos-fish-config/cachyos-config.fish ] || sed -i '/^source \/usr\/share\/cachyos/s/^/# /' "$HOME/.config/fish/config.fish"
    if [ -z "${RICE_TEST:-}" ]; then systemctl --user daemon-reload; systemctl --user enable sync-lockscreen-wallpaper.path 2>/dev/null; fi
    kbuildsycoca6 --noincremental >/dev/null 2>&1
    echo "  Replaced files are in $B"
}

build() {
    say "Compiled parts (they must match your Qt and KWin)"
    local t; t=$(mktemp -d)
    cp -r extras/vibrance "$t/v"
    if (cd "$t/v" && cmake -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_LIBRARY_OUTPUT_DIRECTORY="$t/v/build/lib" && cmake --build build -j"$(nproc)") >"$t/v.log" 2>&1; then
        for k in plugins/vibrance configs/vibrance_config; do
            f=$(find "$t/v/build" -name "${k#*/}.so" | head -1); [ -n "$f" ] && install -Dm755 "$f" "$HOME/.local/lib/qt6/plugins/kwin/effects/$k.so"
        done; echo "  vibrance effect: built"
    else tail -5 "$t/v.log"; bad "The vibrance (color) effect did not build."; fi
    for f in local.island15 local.aero.island1; do
        if bash "$HOME/.local/share/plasma/plasmoids/$f/contents/ui/blur/src/build.sh" >"$t/b.log" 2>&1; then echo "  $f blur: built"
        else tail -5 "$t/b.log"; bad "The blur of $f did not build; the saved copy is used."; fi
    done
    (cd "$HOME/.config/fastfetch/art/anim" && gcc -O2 gaze.c -o gaze.new $(pkg-config --cflags --libs libsystemd) 2>"$t/g.log" && mv gaze.new gaze) && echo "  terminal art: built" || { rm -f "$HOME/.config/fastfetch/art/anim/gaze.new"; bad "The terminal art helper did not build; the saved copy is used."; }
    (cd "$HOME/.config/fastfetch/art/aquarium" && gcc -O2 aquarium.c -o aquarium.new $(pkg-config --cflags --libs libsystemd) -lm 2>"$t/a.log" && mv aquarium.new aquarium) && echo "  terminal aquarium: built" || { rm -f "$HOME/.config/fastfetch/art/aquarium/aquarium.new"; bad "The terminal aquarium did not build; the saved copy is used."; }
    rm -rf "$t"
}

system() {
    say "Login screen, hotspot and system settings (asks for your password)"
    local wall=home/Videos/Wallpapers/ukdsnj7r2f-2prob4-wallsflow-com.mp4 q
    sudo cp -r --no-preserve=ownership system/. / || { bad "System files were not copied."; return; }
    sudo cp "$wall" /usr/share/sddm/themes/halo/background.mp4; sudo cp "$wall" /usr/share/sddm/themes/breeze-video/background.mp4
    sudo cp -r --no-preserve=ownership home/.local/share/icons/{Gothic-Sigil,Aero-Glass} /usr/share/icons/ # the login screens' pointers
    sudo mkdir -p /usr/local/share/fonts/aero; sudo cp home/.local/share/fonts/aero/*.ttf /usr/local/share/fonts/aero/; sudo fc-cache /usr/local/share/fonts
    local a m e w=home/.config/hyper-aero/wallpapers # the Aero login screen's films
    for m in day night; do for e in mp4 jpg; do
        n=; [ $m = night ] && n=-night; sudo cp "$w/aero-motion$n.$e" "/usr/share/sddm/themes/aero/blue-$m.$e"
        for a in red green black; do sudo cp "$w/aero-$a-$m.$e" "/usr/share/sddm/themes/aero/$a-$m.$e"; done
    done; done
    sudo bash extras/login/install.sh "$USER" || bad "The login screen will not follow the theme."
    q=$(qmake6 -query QT_VERSION 2>/dev/null)
    [ "${q%.*}" = "$(cut -d. -f1,2 extras/qt-version.txt)" ] || colorizer
    if [ ! -f /etc/hotspot/settings ]; then
        printf 'SSID=%s\nPASSWORD=%s\n' "$(uname -n)" "$(tr -dc 'a-z0-9' </dev/urandom | head -c 12)" | sudo install -Dm644 /dev/stdin /etc/hotspot/settings
        echo "  Hotspot: new random password made (see it with: hotspot status)"
    fi
    if locale -a | grep -qi '^en_US.utf'; then sudo sed -i '/^LC_TIME=/d' /etc/locale.conf; echo LC_TIME=en_US.UTF-8 | sudo tee -a /etc/locale.conf >/dev/null; fi
    sudo systemctl enable --force sddm || bad "The login screen (sddm) was not turned on."
    [ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/fish ] || sudo chsh -s /usr/bin/fish "$USER"
    [ -f /usr/share/code/resources/app/out/mainImpl.js ] && { bash "$HOME/.local/share/vscode-glass/apply.sh" || bad "VS Code could not be made see-through."; }
}
colorizer() { # Panel Colorizer's compiled half, for a different Qt than the saved one
    local t; t=$(mktemp -d)
    git clone -q --depth 1 --branch v8.3.0 https://github.com/luisbocanegra/plasma-panel-colorizer "$t" &&
    (cd "$t" && cmake -B build -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_PLUGIN=ON -DINSTALL_PLASMOID=OFF && cmake --build build -j"$(nproc)" && sudo cmake --install build) >"$t.log" 2>&1 || { tail -5 "$t.log"; bad "Panel Colorizer's plugin did not build."; }
    rm -rf "$t" "$t.log"
}

apps() { say "Zen and Discord"; python3 -I tools/apps.py install extras; }

for step in "${@:-packages files build system apps}"; do for s in $step; do
    case $s in packages|files|build|system|apps) $s ;; *) echo "Unknown step: $s"; exit 1 ;; esac
done; done
say "Finished"
if [ ${#problems[@]} -gt 0 ]; then echo "Needs a look:"; printf '  - %s\n' "${problems[@]}"; fi
echo "Restart the computer to see everything."
