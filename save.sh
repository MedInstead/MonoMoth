#!/bin/bash
# Copies the current look of this computer into this repo and commits it.
#   ./save.sh ["what changed"]        save and commit
#   ./save.sh --push ["what changed"] the same, then upload to GitHub
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
push=; [ "${1:-}" = --push ] && { push=1; shift; }
msg=${1:-"Save rice $(date '+%F %H:%M')"}

# 0. the desktop as it is now goes into the theme that is on
[ ! -x ~/.local/bin/rice ] || ~/.local/bin/rice save

# 1. files from the home folder (only what changed is copied)
mapfile -t skip < <(sed -n 's/^!/--exclude=\//p' files.txt)
list=$(mktemp); trap 'rm -f "$list"' EXIT
while IFS= read -r f; do
    [ -e "$HOME/$f" ] && echo "$f" >> "$list" || echo "  not on this computer, skipped: $f"
done < <(grep -vE '^(#|!|$)' files.txt)
mkdir -p home
rsync -a -r --delete --exclude=__pycache__ --exclude='*.pyc' "${skip[@]}" --files-from="$list" "$HOME/" home/
[ ! -x ~/.local/bin/rice ] || ~/.local/bin/rice strip home # each theme's settings are in its own folder
python3 -I tools/clean.py home files.txt   # drops private and ever-changing bits, replaces the home path

# 2. system files (only ones readable without a password; the hotspot's own password is never saved)
while IFS= read -r f; do
    [ -e "$f" ] && rsync -aR --no-owner --no-group --exclude=background.mp4 --exclude='*-day.*' --exclude='*-night.*' "$f" system/ || echo "  not on this computer, skipped: $f"
done <<'LIST'
/etc/sddm.conf.d/10-rice.conf
/etc/NetworkManager/conf.d/90-hotspot-ap0.conf
/usr/local/bin/hotspot
/usr/local/libexec/rice-login
/etc/rice-login.conf
/usr/share/sddm/themes/halo
/usr/share/sddm/themes/aero
/usr/share/sddm/themes/breeze-video
/usr/lib/qt6/qml/org/kde/plasma/panelcolorizer
LIST

# the login screen follows the theme by itself, so the saved copy always names the first one
sed -i 's/^Current=.*/Current=halo/; s/^CursorTheme=.*/CursorTheme=Gothic-Sigil/' system/etc/sddm.conf.d/10-rice.conf
sed -i 's/^var accent.*/var accent = "blue", mode = "day", still = "blue-day.jpg"/' system/usr/share/sddm/themes/aero/look.js

# 3. source of the vibrance effect, Zen's and Discord's looks, and what is installed
[ -d ~/Projects/vibrance/src ] && rsync -a --delete --exclude=.git --exclude='build*' --exclude=install.sh ~/Projects/vibrance/ extras/vibrance/
python3 -I tools/apps.py save extras
pacman -Qqe > extras/all-packages-here.txt
qmake6 -query QT_VERSION > extras/qt-version.txt 2>/dev/null || true

# 4. refuse to save anything that looks like a secret
python3 -I tools/check.py

git add -A
if git diff --cached --quiet; then echo "Nothing changed since the last save."
else git commit -qm "$msg" -m "${RICE_TRAILER:-}"; echo "Saved: $msg"; git show --stat --format= HEAD | tail -1; fi
if [ -n "$push" ]; then git push -u origin HEAD; fi
