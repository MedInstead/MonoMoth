# MonoMoth

A monochrome, gothic-botanical KDE Plasma 6 desktop: skulls, moths, frosted glass and JetBrainsMono.
Made for CachyOS / Arch with Plasma 6.8 on Wayland, 1920x1080.

It comes with a second theme, **Frutiger Aero**: glass, gel buttons, bubbles and blue skies, in four colors, by day and by
night. One button switches the whole desktop between them.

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

## Switch themes

Press **Theme** in the island at the top (Meta+I), or run:

```
rice                  # which themes there are, and which one is on
rice use aero         # or: rice use monomoth
rice undo             # put back how everything was before the last switch
```

A switch takes about four seconds and changes the panels, widgets, wallpaper, colors, icons, pointer, fonts, sounds, window
frames, terminal, Dolphin, VS Code, and the lock, loading and login screens. Shortcuts, touchpad, apps and files are shared. The
theme you leave is saved first, and a switch that fails is put back by itself. `rice new <id> <name>` starts a third theme as a
copy of the one that is on.

In Frutiger Aero, the glass orbs in the top corners open the phone and the control panel; middle-click one for the radial menu,
right-click for everything else. Colors, day/night and **All looks** are in the island. The weather stays off until you enter a
city in the control panel.

## Game mode

Press **Game** in the island before you play, and again afterwards. While it is on, the animated widgets hold still: behind a
game, each of their updates makes the blur redraw. Windows, blur and colors stay as they are. KDE's Power Saver mode does the
same by itself, and everything moves again when you leave it. Game mode from a terminal:

```
rice game             # on or off?
rice game toggle      # also: on, off
```

It works in every theme. A new theme made with `rice new` keeps it; only a widget you add that moves all the time has to be told:
copy `Gaming.qml` from `local.lyrics8/contents/ui` beside its QML files and let its timers and animations run only while that is not `on`.

On a laptop with Intel UHD graphics, the main menu of Hollow Knight: Silksong went from about 70-85 to 125 frames per second (without a
frame limit).

## Save changes

```
./save.sh --push "what changed"
```

This saves the theme that is on, and leaves the other one alone. `files.txt` lists what is saved, and
`home/.local/share/rice/look.list` what belongs to a theme. A save stops by itself if something looks like a password, key or e-mail address.

## What is in it

| Part | Where |
|---|---|
| HUD Island, HUD Lyrics, Moth Tray, desktop switcher, hotspot button | `home/.local/share/plasma/plasmoids/local.*` |
| Lock, loading and login screens (Halo) | `plasma/shells/local.halo`, `plasma/look-and-feel/local.halo.splash`, `system/usr/share/sddm/themes/halo` |
| Volume and brightness popup, sounds | `home/.local/share/hud-osd`, `sounds/hud-soft` |
| Mouse pointers Gothic Sigil and Bone White (the button under POINTER in the HUD Island goes through every pointer in your icon folder, also ones you add) | `home/.local/share/icons` |
| Konsole colors, prompt, animated greeting | `konsole`, `.config/fish/ash-bone.fish`, `.config/fastfetch` |
| See-through Dolphin and VS Code | `.config/Kvantum`, `vscode-glass` |
| Shortcuts, window effects and everything both themes share | `home/.config` |
| The theme switcher, game mode and each theme's own settings | `home/.local/share/rice` |
| Frutiger Aero: phone, desktop widgets, effects, looks | `home/.config/quickshell`, `home/.config/hyper-aero` |
| Frutiger Aero: island, tray, lyrics, desktops, screens, pointer | `plasma/plasmoids/local.aero.*`, `plasma/shells/local.aero`, `icons/Aero-Glass` |
| Frutiger Aero: living aquarium in the terminal (type `aquarium` for a full one) | `.config/fish/aero.fish`, `.config/fastfetch/art/aquarium` |
| Login screen helper: may only choose between the two listed login screens | `extras/login` |

## Not included

Passwords and accounts, your notes in the island, Wi-Fi networks, the hotspot password (a new one is made), monitor layout, desktop icon
positions, the apps themselves beyond `packages.txt`, and your own documents.

## Credits

Other people's work, each under its own license: Monochrome (pwyde), a2n.kuro (bouteillerAlan), Yet Another Monochrome
Icon Set, [Gothic Sigil Cursor](https://github.com/CYoJkoY/GothicSigilCursor) (CYoJkoY, CC BY 4.0, converted to Linux with small
changes), [Bone-cursor](https://store.kde.org/p/2136527) (darkeye90, CC BY-SA, made white), Bibata cursors, Panel Colorizer / Audio Visualizer / Smart Video Wallpaper (luisbocanegra), KDE Control Station
(EliverLara), YoRHa HUD (AxZoRos), Now Playing (ruinivist), Chorus (Netherizzium), Media Player Improved (Qehbr), Thermal
Monitor (olib), CatWalk R, OnlyLyrics, Vibrance (ABu33) and the cava shader authors.

**Frutiger Aero** is built on [HYPER·AERO](https://github.com/jotaperom/hyper-aero) by jotaperom, a Hyprland desktop under the
GPL-3.0: the phone, desktop widgets, music glow, radial menu, studio, looks, sounds and all its wallpapers come from there. In December
2026 they were changed to run on KDE Plasma, and the parts that belong to Hyprland were removed. The Aero parts of this repo
(`hyper-aero`, `quickshell`, `local.aero*`, the `aero` login screen, `Aero-Glass`) are therefore under the
[GPL-3.0](licenses/GPL-3.0.txt) too. Fonts: Exo 2, Michroma and Tenor Sans (SIL Open Font License, texts beside the fonts).

**Wallpaper source (MonoMoth):** [Calavera on WallsFlow](https://wallsflow.com/live-wallpapers/other/1596-calavera.html), which labels it as
Hunt: Showdown art. The original artist is not known to me. The wallpapers belong to their makers; if one is yours and
you want it credited differently or removed, please open an issue.
