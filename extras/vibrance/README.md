# Vibrance

Color vibrance (saturation) adjustment for KDE Plasma on Wayland with Mesa.
Similar to VibranceGUI on Windows.

## Installation

```bash
./install.sh
```

## Usage

### CLI

```bash
vibrance-ctl          # Show current value
vibrance-ctl 130      # Set saturation (100 = normal, 150 = vibrant)
vibrance-ctl 100      # Reset to normal
```

### KDE Settings

1. System Settings → Desktop Effects
2. Search: "Vibrance"
3. Enable and adjust the value

## Building manually

```bash
cmake -B build -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build
sudo cmake --install build
```

## Cleaning

```bash
./install.sh clean
```

## Uninstalling

```bash
sudo rm /usr/lib/qt6/plugins/kwin/effects/plugins/vibrance.so
sudo rm /usr/local/bin/vibrance-ctl
kwriteconfig6 --file kwinrc --group Plugins --key vibranceEnabled false
qdbus6 org.kde.KWin /KWin org.kde.KWin.reconfigure
```

## How it works

Installs a KWin desktop effect plugin that uses KDE Plasma's built-in
saturation shader via the `WindowPaintData::multiplySaturation()` API
to adjust color saturation for all windows.

- Works natively on Wayland (no root/sudo needed at runtime)
- Compatible with Mesa/AMD/Intel GPUs
- No extra dependencies beyond KDE Plasma
