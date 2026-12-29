#!/bin/bash
# Puts VS Code back to its normal solid window.
D=~/.local/share/vscode-glass; F=/usr/share/code/resources/app/out/mainImpl.js
[ -f ~/.config/Code/User/glass.css ] && mv ~/.config/Code/User/glass.css "$D/glass.css.off"
grep -q '/\*glass\*/' "$F" && sudo install -o root -g root -m "$(stat -c %a "$F")" "$D/mainImpl.orig.js" "$F"
echo "Done. Restart VS Code. The leftover lines in its settings.json (terminal/minimap background, window.controlsStyle) can be deleted."
