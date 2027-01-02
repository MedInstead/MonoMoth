#!/bin/bash
# System side of the HUD Island widget. "state" prints key=value lines; the rest are actions.
export LC_ALL=C.UTF-8
BC="org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl"
NL="org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight"
desktop_file(){ local d; for d in "$HOME/.local/share/applications" /usr/local/share/applications /usr/share/applications; do [ -f "$d/$1.desktop" ] && { echo "$d/$1.desktop"; return; }; done; }
wifi(){ [ "$(nmcli radio wifi)" = enabled ] && echo on || echo off; }
bt(){ bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo on || echo off; }
night(){ [ "$(qdbus6 $NL.enabled 2>/dev/null)" = true ] && echo on || echo off; }
awake(){ systemctl --user is-active -q hud-awake && echo on || echo off; }
cursor(){ kreadconfig6 --file kcminputrc --group Mouse --key cursorTheme; }
AERO="$HOME/.config/hyper-aero"
case $1 in
accent) python3 "$AERO/scripts/night-deck.py" accent "$2" ;;
daynight) python3 "$AERO/scripts/night-deck.py" toggle ;;
carousel) "$AERO/scripts/aero-shell" carousel ;;
state)
  echo "wifi=$(wifi)"
  echo "ssid=$(nmcli -t -f TYPE,STATE,CONNECTION device | awk -F: '$1=="wifi"&&$2=="connected"{sub(/^[^:]*:[^:]*:/,"");print;exit}')"
  echo "bt=$(bt)"; echo "btdev=$(timeout 2 bluetoothctl devices Connected 2>/dev/null | head -1 | cut -d' ' -f3-)"
  echo "hotspot=$(systemctl is-active -q hotspot-ap && echo on || echo off)"
  echo "night=$(night)"; echo "awake=$(awake)"
  echo "mic=$(pactl get-source-mute @DEFAULT_SOURCE@ | grep -q yes && echo off || echo on)"
  echo "profile=$(powerprofilesctl get)"
  echo "cursor=$(cursor)"
  echo "accent=$(cat "$AERO/theme/accent" 2>/dev/null || echo blue)"; echo "mode=$(cat "$AERO/theme/mode" 2>/dev/null || echo day)"
  echo "bright=$(qdbus6 $BC.brightness)"; echo "brightmax=$(qdbus6 $BC.brightnessMax)"
  for b in /sys/class/power_supply/BAT*; do [ -d "$b" ] && { echo "bat=$(cat "$b/capacity")"; echo "batstate=$(cat "$b/status")"; break; }; done
  echo "uptime=$(uptime -p | sed 's/^up //')" ;;
wifi) nmcli radio wifi "$([ "$(wifi)" = on ] && echo off || echo on)" ;;
bt) bluetoothctl power "$([ "$(bt)" = on ] && echo off || echo on)" ;;
hotspot) hotspot toggle | cat ;;
mic) pactl set-source-mute @DEFAULT_SOURCE@ toggle ;;
night) if [ "$(night)" = on ]; then v=false; else v=true; kwriteconfig6 --notify --file kwinrc --group NightColor --key Mode Constant; fi
  kwriteconfig6 --notify --file kwinrc --group NightColor --key Active --type bool $v ;;
awake) if [ "$(awake)" = on ]; then systemctl --user stop hud-awake; else systemd-run --user -q --collect --unit=hud-awake kde-inhibit --power --screenSaver sleep infinity; fi ;;
profile) case $(powerprofilesctl get) in power-saver) n=balanced;; balanced) n=performance;; *) n=power-saver;; esac; powerprofilesctl set $n ;;
pointers) python3 "${0%/*}/pointers.py" list ;;
cursor) n=$(python3 "${0%/*}/pointers.py" size "$2") || exit 2
  kwriteconfig6 --notify --file kcminputrc --group Mouse --key cursorSize $n # first: --size would be forgotten at logout
  plasma-apply-cursortheme "$2" 2>/dev/null ;;
bright) qdbus6 $BC.setBrightnessSilent "$2" ;;
launch) f=$(desktop_file "$2"); [ -n "$f" ] && kioclient exec "$f" ;;
apps) shift; for a; do f=$(desktop_file "$a"); [ -n "$f" ] && echo "$a|$(sed -n 's/^Name=//p' "$f" | head -1)|$(sed -n 's/^Icon=//p' "$f" | head -1)"; done ;;
shot) spectacle -r ;;
record) spectacle -R region ;;
color) n=$(gdbus call --session --timeout 120 --dest org.kde.KWin --object-path /ColorPicker --method org.kde.kwin.ColorPicker.pick | grep -oE '[0-9]{6,}' | tail -1)
  [ -n "$n" ] && { h=$(printf '#%06X' $((n & 0xFFFFFF))); qdbus6 org.kde.klipper /klipper org.kde.klipper.klipper.setClipboardContents "$h"; notify-send -a "Aero Island" -i color-picker "Color copied" "$h"; } ;;
calc) timeout 4 qalc -t -- "$2" 2>&1 | tail -1 ;;
theme) "$HOME/.local/bin/rice" next ;;
game) "$HOME/.local/bin/rice" game toggle ;;
saver) "$HOME/.local/bin/rice" game saver ;;
lock) loginctl lock-session ;;
sleep) systemctl suspend ;;
power) qdbus6 org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptAll ;;
notify) notify-send -a "Aero Island" -i chronometer "$2" "$3"; pw-play /usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga ;;
*) exit 2 ;;
esac
