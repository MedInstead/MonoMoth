#!/bin/bash
# Makes VS Code's window able to be see-through. Run again after a VS Code update.
set -e
D=~/.local/share/vscode-glass; F=/usr/share/code/resources/app/out/mainImpl.js
if grep -q '/\*glass\*/' "$F"; then echo "Already applied."; exit 0; fi
cp "$F" "$D/mainImpl.orig.js"; cp "$F" "$D/new.js"
python3 -I "$D/patch.py" "$D/new.js"
sudo install -o root -g root -m "$(stat -c %a "$F")" "$D/new.js" "$F"; rm "$D/new.js"
echo "Done. Restart VS Code."
