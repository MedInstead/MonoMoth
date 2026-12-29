#!/bin/bash
# The KDE side of the phone, the radial menu and the control panel.
BC="org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl"
KL="org.kde.klipper /klipper org.kde.klipper.klipper"
quiet(){ local u; u=$(kreadconfig6 --file plasmanotifyrc --group DoNotDisturb --key Until); [ -n "$u" ] && [ "$(date -d "$(awk -F, '{printf "%04d-%02d-%02d %02d:%02d:%02d",$1,$2,$3,$4,$5,$6}' <<<"$u")" +%s 2>/dev/null || echo 0)" -gt "$(date +%s)" ]; }
case $1 in
bri) if [ -n "$2" ]; then m=$(qdbus6 $BC.brightnessMax) && qdbus6 $BC.setBrightnessSilent $(( (m * $2 + 50) / 100 )); else m=$(qdbus6 $BC.brightnessMax 2>/dev/null); [ "${m:-0}" -gt 0 ] && echo $(( ($(qdbus6 $BC.brightness) * 100 + m / 2) / m )) || echo -1; fi ;;
dnd) if [ "$2" = get ]; then quiet && echo true || echo false
  elif quiet; then kwriteconfig6 --notify --file plasmanotifyrc --group DoNotDisturb --key Until --delete
  else kwriteconfig6 --notify --file plasmanotifyrc --group DoNotDisturb --key Until "$(date -d '+1 year' '+%Y,%-m,%-d,%-H,%-M,%-S')"; fi ;;
shot) case $2 in window) spectacle -a ;; full) spectacle -f ;; *) spectacle -r ;; esac ;;
rec) case $2 in region) spectacle -R region ;; *) spectacle -R screen ;; esac ;;
color) n=$(gdbus call --session --timeout 120 --dest org.kde.KWin --object-path /ColorPicker --method org.kde.kwin.ColorPicker.pick | grep -oE '[0-9]{6,}' | tail -1)
  [ -n "$n" ] && { h=$(printf '#%06X' $((n & 0xFFFFFF))); qdbus6 $KL.setClipboardContents "$h"; notify-send -a NEXUS -i color-picker "Color copied" "$h"; } ;;
night) if [ "$2" = get ]; then kreadconfig6 --file kwinrc --group NightColor --key Active --default false
  else [ "$("$0" night get)" = true ] && v=false || { v=true; kwriteconfig6 --notify --file kwinrc --group NightColor --key Mode Constant; }; kwriteconfig6 --notify --file kwinrc --group NightColor --key Active --type bool $v; fi ;;
rings) # light rings on a click; the effect starts switched off, so it is toggled on after loading, and it only reads its settings when asked to
  E="qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects"; [ "$2" = off ] && v=false || v=true
  [ "$2" = start ] || kwriteconfig6 --file kwinrc --group Plugins --key mouseclickEnabled --type bool $v
  $E.unloadEffect mouseclick >/dev/null; [ $v = true ] && [ "$(kreadconfig6 --file kwinrc --group Plugins --key mouseclickEnabled)" = true ] && { $E.loadEffect mouseclick >/dev/null; sleep .3; qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut ToggleMouseClick; $E.reconfigureEffect mouseclick; } ;;
lock) loginctl lock-session ;;
power) qdbus6 org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptAll ;;
clip) case $2 in
  list) exec python3 - <<'P'
import dbus
k = dbus.Interface(dbus.SessionBus().get_object("org.kde.klipper", "/klipper"), "org.kde.klipper.klipper")
for i, t in enumerate(k.getClipboardHistoryMenu()[:80]): print(f"{i}\t" + (" ".join(str(k.getClipboardHistoryItem(i)).split())[:300] or "[[ binary data ]]"))
P
  ;;
  pick) exec python3 - "${3%%$'\t'*}" <<'P'
import dbus, sys
k = dbus.Interface(dbus.SessionBus().get_object("org.kde.klipper", "/klipper"), "org.kde.klipper.klipper"); k.setClipboardContents(k.getClipboardHistoryItem(int(sys.argv[1])))
P
  ;;
  set) qdbus6 $KL.setClipboardContents "$3" ;;
  wipe) qdbus6 $KL.clearClipboardHistory ;; esac ;;
*) echo "kde.sh bri [N]|dnd [get]|shot|rec|color|lock|power|clip list|pick|set|wipe" >&2; exit 1 ;;
esac
