# MonoMoth

A monochrome, gothic-botanical KDE Plasma 6 desktop: skulls, moths, frosted glass and JetBrainsMono.
Made for CachyOS / Arch with Plasma 6.8 on Wayland, 1920x1080.

## Set it up on a fresh install

```
sudo pacman -S --needed git
git clone https://github.com/MedInstead/MonoMoth ~/Projects/MonoMoth
cd ~/Projects/MonoMoth
./install.sh
```

Restart afterwards. It asks for your password for packages, the login screen and VS Code.
Anything it replaces is kept in `~/.local/share/rice-backup/<date>`.

Then, for the two apps that need to exist first:
- **Zen**: open it once, close it, run `./install.sh apps`
- **Discord**: install [Vencord](https://vencord.dev), then run `./install.sh apps`

You can also run single steps: `./install.sh packages`, `files`, `build`, `system`, `apps`.
After a big Plasma or Qt update, `./install.sh build` recompiles the parts that depend on it.
After a VS Code update, `~/.local/share/vscode-glass/apply.sh` makes it see-through again.

## Save changes

```
./save.sh --push "what changed"
```

`files.txt` lists what is saved. A save stops by itself if something looks like a password, key or e-mail address.

## What is in it

| Part | Where |
|---|---|
| HUD Island, HUD Lyrics, Moth Tray, desktop switcher, hotspot button | `home/.local/share/plasma/plasmoids/local.*` |
| Lock, loading and login screens (Halo) | `plasma/shells/local.halo`, `plasma/look-and-feel/local.halo.splash`, `system/usr/share/sddm/themes/halo` |
| Volume and brightness popup, sounds | `home/.local/share/hud-osd`, `sounds/hud-soft` |
| Mouse pointers Gothic Sigil and Bone White (switch in the HUD Island, under POINTER) | `home/.local/share/icons` |
| Konsole colors, prompt, animated greeting | `konsole`, `.config/fish/ash-bone.fish`, `.config/fastfetch` |
| See-through Dolphin and VS Code | `.config/Kvantum`, `vscode-glass` |
| Panels, widgets, shortcuts, window effects | `home/.config` |

## Not included

Passwords and accounts, Wi-Fi networks, the hotspot password (a new one is made), monitor layout, desktop icon
positions, the apps themselves beyond `packages.txt`, and your own documents.

## Credits

Other people's work, each under its own license: Monochrome (pwyde), a2n.kuro (bouteillerAlan), Yet Another Monochrome
Icon Set, [Gothic Sigil Cursor](https://github.com/CYoJkoY/GothicSigilCursor) (CYoJkoY, CC BY 4.0, converted to Linux with small
changes), [Bone-cursor](https://store.kde.org/p/2136527) (darkeye90, CC BY-SA, made white), Bibata cursors, Panel Colorizer / Audio Visualizer / Smart Video Wallpaper (luisbocanegra), KDE Control Station
(EliverLara), YoRHa HUD (AxZoRos), Now Playing (ruinivist), Chorus (Netherizzium), Media Player Improved (Qehbr), Thermal
Monitor (olib), CatWalk R, OnlyLyrics, Vibrance (ABu33), Transparent Zen (sameerasw) and the cava shader authors.

**Wallpaper source:** [Calavera on WallsFlow](https://wallsflow.com/live-wallpapers/other/1596-calavera.html), which labels it as
Hunt: Showdown art. The original artist is not known to me. The wallpapers belong to their makers; if one is yours and
you want it credited differently or removed, please open an issue.
