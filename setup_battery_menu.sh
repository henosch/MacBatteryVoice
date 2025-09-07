#!/bin/bash
set -euo pipefail
have(){ command -v "$1" >/dev/null 2>&1; }
# ===== 1) Homebrew installieren (falls fehlt) =====
if ! have brew; then
  echo "→ Installiere Homebrew…"
  if ! /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; then
    echo "Fehler: Homebrew-Installation fehlgeschlagen." >&2
    exit 1
  fi
  if [ -x /opt/homebrew/bin/brew ]; then
    if ! grep -Fx 'eval "$(/opt/homebrew/bin/brew shellenv)"' "$HOME/.zshrc" > /dev/null; then
      echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$HOME/.zshrc"
    fi
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [ -x /usr/local/bin/brew ]; then
    if ! grep -Fx 'eval "$(/usr/local/bin/brew shellenv)"' "$HOME/.zshrc" > /dev/null; then
      echo 'eval "$(/usr/local/bin/brew shellenv)"' >> "$HOME/.zshrc"
    fi
    eval "$(/usr/local/bin/brew shellenv)"
  else
    echo "Fehler: Homebrew-Binär nicht gefunden." >&2
    exit 1
  fi
fi
# ===== 2) Tools installieren =====
if ! have terminal-notifier; then
  echo "→ Installiere terminal-notifier…"
  if ! brew install terminal-notifier; then
    echo "Fehler: Installation von terminal-notifier fehlgeschlagen." >&2
    exit 1
  fi
fi
if [ ! -d "/Applications/SwiftBar.app" ] && ! mdfind "kMDItemCFBundleIdentifier == 'com.amebalabs.SwiftBar'" | grep -q .; then
  echo "→ Installiere SwiftBar…"
  if ! brew install --cask swiftbar; then
    echo "Fehler: Installation von SwiftBar fehlgeschlagen." >&2
    exit 1
  fi
fi
# ===== 3) SwiftBar-Plugin (präzise % aus ioreg, rotes Icon bei ≤20%, Soundausgabe) =====
PLUG_DIR="$HOME/Library/Application Support/SwiftBar/Plugins"
mkdir -p "$PLUG_DIR"
# Entferne alle alten battery-raw Plugins, um doppelte Anzeige zu verhindern
find "$PLUG_DIR" -type f -name "battery-raw*.sh" -delete
PLUGIN="$PLUG_DIR/battery-raw.1m.sh"
cat > "$PLUGIN" <<'EOF'
#!/bin/bash
set -euo pipefail
get_ioreg_pct(){
  ioreg -rc AppleSmartBattery 2>/dev/null | awk -F= '
    /AppleRaw(Current|Max)Capacity/ { gsub(/[^0-9]/,"",$2); a[++i]=$2 }
    END { if (i==2 && a[2]>0) printf "%.0f", (100*a[1]/a[2]); }'
}
get_pmset_pct(){
  pmset -g batt | grep -Eo '[0-9]+%' | tr -d '%'
}
pct="$(get_ioreg_pct)"; [ -z "${pct:-}" ] && pct="$(get_pmset_pct)" || true
pct="${pct:-0}"
src="$(pmset -g batt | head -1 | awk -F"'" '{print $2}')"
if [ "$src" = "AC Power" ]; then
  icon="🔌"
else
  if [ "$pct" -ge 50 ]; then
    icon="🟩"
  elif [ "$pct" -ge 28 ]; then
    icon="🟦"
  elif [ "$pct" -ge 18 ]; then
    icon="🟧"
  else
    icon="🟥"
  fi
fi
# Pfad für Statusdatei und Sounddatei
status_file="/tmp/battery_low_sound_triggered"
sound_file="/System/Library/Sounds/Glass.aiff"
if [ "$pct" -le 20 ] && [ ! -f "$status_file" ] && [ -f "$sound_file" ]; then
  say "Batterie niedrig: $pct Prozent" &
  touch "$status_file"
fi
if [ "$pct" -gt 20 ] && [ -f "$status_file" ]; then
  rm "$status_file"
fi
echo "$icon${pct}%"
echo "---"
echo "Quelle: $src"
echo "Präzise (ioreg): $(get_ioreg_pct)%"
echo "Aufgerundet (pmset): $(get_pmset_pct)%"
ioreg -rc AppleSmartBattery 2>/dev/null | awk -F= '
  /AppleRawCurrentCapacity|AppleRawMaxCapacity|CycleCount|IsCharging|ExternalConnected|MaxCapacity/ {
    gsub(/[ \t\"]/,"",$1); gsub(/[ \t\"]/,"",$2); printf "%-22s %s\n",$1,$2
  }'
echo "---"
echo "Batterie-Einstellungen öffnen | href=x-apple.systempreferences:com.apple.preference.battery"
echo "Jetzt aktualisieren | refresh=true"
EOF
chmod +x "$PLUGIN"
# SwiftBar wird über LaunchAgent gestartet - keine direkte Ausführung nötig
killall SwiftBar 2>/dev/null || true
# ===== 4) SwiftBar Autostart via LaunchAgent =====
LA_DIR="$HOME/Library/LaunchAgents"; mkdir -p "$LA_DIR"
LA_PLIST="$LA_DIR/com.user.swiftbar.plist"
if [ -d "/Applications/SwiftBar.app" ]; then
  SWIFTBAR_BIN="/Applications/SwiftBar.app/Contents/MacOS/SwiftBar"
else
  SWIFTBAR_BIN="$(mdfind "kMDItemCFBundleIdentifier == 'com.amebalabs.SwiftBar'" | head -n1)/Contents/MacOS/SwiftBar"
fi
cat > "$LA_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.user.swiftbar</string>
  <key>LimitLoadToSessionType</key><string>Aqua</string>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><false/>
  <key>ProgramArguments</key>
  <array><string>$SWIFTBAR_BIN</string></array>
</dict></plist>
EOF
launchctl unload "$LA_PLIST" 2>/dev/null || true
launchctl load "$LA_PLIST"
# ===== 5) Battery-Notifier (Loop + Flags, raw-%, Sound bei ≤15%) =====
BATTERY_DIR="$HOME/.local/battery"
mkdir -p "$BATTERY_DIR"
SCRIPT_PATH="$BATTERY_DIR/battery_notify.sh"
cat > "$SCRIPT_PATH" <<'SCRIPT_EOF'
#!/bin/bash
set -euo pipefail
# --- Optionen ---
LOG_ENABLE=1
LOGFILE="$HOME/Library/Logs/com.user.battery.log"
FLAG_AC="$HOME/.local/battery/.battery_ac_flag"
FLAG_BATTERY="$HOME/.local/battery/.battery_battery_flag"
FLAG_80="$HOME/.local/battery/.battery_80_flag"
FLAG_LOW25="$HOME/.local/battery/.battery_low25_flag"
FLAG_LOW15="$HOME/.local/battery/.battery_low15_flag"
SOUND_LOW15="$HOME/.local/battery/.battery_low15_sound_triggered"
SOUND_80="$HOME/.local/battery/.battery_80_sound_triggered"
SOUND_LOW15_TIMESTAMP="$HOME/.local/battery/.battery_low15_last_sound"
SOUND_FILE="/System/Library/Sounds/Glass.aiff"
# Boot-Grace (vermeidet Fehlalarme direkt nach Neustart)
boottime=$(sysctl -n kern.boottime | awk -F'[ ,}]+' '{print $4}')
uptime_sec=$(( $(date +%s) - boottime ))
if (( uptime_sec < 120 )); then exit 0; fi
if [[ "$LOG_ENABLE" -eq 1 ]]; then
  mkdir -p "$(dirname "$LOGFILE")"
  exec >> "$LOGFILE" 2>&1
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] → Script-Start"
fi
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
get_ioreg_pct(){
  ioreg -rc AppleSmartBattery 2>/dev/null | awk -F= '
    /AppleRaw(Current|Max)Capacity/ { gsub(/[^0-9]/,"",$2); a[++i]=$2 }
    END { if (i==2 && a[2]>0) printf "%.0f", (100*a[1]/a[2]); }'
}
get_pmset_pct(){
  pmset -g batt | grep -Eo '[0-9]+%' | tr -d '%'
}
while true; do
  now="$(date '+%Y-%m-%d %H:%M:%S')"
  powerSource="$(pmset -g batt | head -1 | awk -F"'" '{print $2}')"
  pct="$(get_ioreg_pct)"; if [[ -z "${pct:-}" ]]; then pct=$(get_pmset_pct); fi
  pct="${pct:-0}"
  ioreg_pct="$(get_ioreg_pct)"
  pmset_pct="$(get_pmset_pct)"
  [[ "$LOG_ENABLE" -eq 1 ]] && echo "[$now] Source:$powerSource Level (ioreg):${ioreg_pct:-0}% Level (pmset):${pmset_pct:-0}%"
  if [[ "$powerSource" == "AC Power" ]]; then
    # AC einmalig melden
    if [[ ! -f "$FLAG_AC" ]]; then
      [[ "$LOG_ENABLE" -eq 1 ]] && echo "[$now] AC angeschlossen → Notify"
      terminal-notifier -title "🔌 Ladegerät angeschlossen" -message "Dein Mac lädt jetzt."
      say "Ladegerät angeschlossen" &
      touch "$FLAG_AC"
      # Battery-Flag zurücksetzen da AC angeschlossen
      [[ -f "$FLAG_BATTERY" ]] && rm -f "$FLAG_BATTERY"
    fi
    # 80% einmalig melden und wiederholter Sound
    if (( pct >= 80 )) && [[ ! -f "$FLAG_80" ]]; then
      [[ "$LOG_ENABLE" -eq 1 ]] && echo "[$now] 80% erreicht → Notify"
      terminal-notifier -title "🔋 Akku 80%" -message "Dein Akku hat 80% erreicht."
      if [ -f "$SOUND_FILE" ]; then
        say "Batterie kritisch: $pct Prozent" &
      fi
      touch "$FLAG_80"
      touch "$SOUND_80"
    fi
    # Wiederholter Sound bei ≥80 % und <82 %, solange geladen wird
    if (( pct >= 80 && pct < 82 )) && [[ -f "$SOUND_80" ]] && [ -f "$SOUND_FILE" ]; then
      [[ "$LOG_ENABLE" -eq 1 ]] && echo "[$now] Bei 80-82% → Sound"
      afplay "$SOUND_FILE" 2>/dev/null &
    fi
    # Flags pflegen
    if (( pct < 79 )) && [[ -f "$FLAG_80" ]]; then rm -f "$FLAG_80"; fi
    if (( pct >= 82 )) || [[ ! -f "$SOUND_80" ]]; then rm -f "$SOUND_80"; fi
    [[ -f "$FLAG_LOW25" ]] && rm -f "$FLAG_LOW25"
    [[ -f "$FLAG_LOW15" ]] && rm -f "$FLAG_LOW15"
    [[ -f "$SOUND_LOW15" ]] && rm -f "$SOUND_LOW15"
  else
    # Auf Batterie: AC-Trennung einmalig melden
    if [[ ! -f "$FLAG_BATTERY" ]]; then
      [[ "$LOG_ENABLE" -eq 1 ]] && echo "[$now] Ladegerät getrennt → Notify"
      terminal-notifier -title "🔋 Ladegerät getrennt" -message "Läuft jetzt auf Batterie."
      say "Ladegerät getrennt" &
      touch "$FLAG_BATTERY"
    fi
    # Flags zurücksetzen
    [[ -f "$FLAG_80" ]] && rm -f "$FLAG_80"
    [[ -f "$SOUND_80" ]] && rm -f "$SOUND_80"
    # Low-Battery 25% (einmalig je Zyklus)
    if (( pct <= 25 )); then
      if [[ ! -f "$FLAG_LOW25" ]]; then
        [[ "$LOG_ENABLE" -eq 1 ]] && echo "[$now] Unter 25% → Warnung"
        terminal-notifier -title "⚠️ Akkuwarnung" -message "Unter 25% – bitte laden!"
        say "Batterie niedrig: $pct Prozent" &
        touch "$FLAG_LOW25"
      fi
    else
      [[ -f "$FLAG_LOW25" ]] && rm -f "$FLAG_LOW25"
    fi
    # Low-Battery 15% (einmalige Benachrichtigung, wiederholte Sprachansage alle 5 min)
    if (( pct <= 15 )); then
      # Einmalige Benachrichtigung
      if [[ ! -f "$FLAG_LOW15" ]]; then
        [[ "$LOG_ENABLE" -eq 1 ]] && echo "[$now] Unter 15% → Warnung"
        terminal-notifier -title "⚠️ Kritische Akkuwarnung" -message "Unter 15% – sofort laden!"
        touch "$FLAG_LOW15"
      fi
      # Sprachansage alle 5 Minuten (300 Sekunden)
      current_time=$(date +%s)
      if [[ ! -f "$SOUND_LOW15_TIMESTAMP" ]] || (( current_time - $(cat "$SOUND_LOW15_TIMESTAMP" 2>/dev/null || echo 0) >= 300 )); then
        [[ "$LOG_ENABLE" -eq 1 ]] && echo "[$now] Unter 15% → Sprachansage"
        say "Batterie kritisch: $pct Prozent" &
        echo "$current_time" > "$SOUND_LOW15_TIMESTAMP"
      fi
    else
      [[ -f "$FLAG_LOW15" ]] && rm -f "$FLAG_LOW15"
      [[ -f "$SOUND_LOW15" ]] && rm -f "$SOUND_LOW15"
      [[ -f "$SOUND_LOW15_TIMESTAMP" ]] && rm -f "$SOUND_LOW15_TIMESTAMP"
    fi
  fi
  sleep 300
done
SCRIPT_EOF
chmod +x "$SCRIPT_PATH"
# ===== 6) LaunchAgent für Notifier =====
BAT_PLIST="$LA_DIR/com.user.battery.plist"
cat > "$BAT_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.user.battery</string>
  <key>LimitLoadToSessionType</key><string>Aqua</string>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>$SCRIPT_PATH</string>
  </array>
</dict></plist>
EOF
launchctl unload "$BAT_PLIST" 2>/dev/null || true
launchctl load "$BAT_PLIST"
echo "✅ Fertig."
echo "• Menüleisten-Anzeige (SwiftBar) aktiv: $PLUGIN"
echo "• Notifier-Agent läuft: $BAT_PLIST"
echo "• Logdatei: ~/Library/Logs/com.user.battery.log"
echo "• Überwachungsordner: ~/.local/battery/"