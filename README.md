# 🔋 MacBatteryVoice

*[🇩🇪 Deutsch](#-deutsch) | [🇬🇧 English](#-english)*

---

## 🇩🇪 Deutsch

**MacBatteryVoice** ist ein intelligentes Batterie-Überwachungssystem für macOS mit deutscher Sprachausgabe und präziser Batteriestandsanzeige in der Menüleiste.

### ✨ Features

- 🎯 **Präzise Batteriewerte** aus `ioreg` (nicht gerundete Systemwerte)
- 🗣️ **Deutsche Sprachansagen** für alle Batterieereignisse
- 🔌 **Smart Notifications** für Ladegerät anschließen/trennen
- ⚠️ **Mehrstufige Warnungen** bei niedrigem Batteriestand
- 📊 **Farbcodierte Menüleisten-Anzeige** via SwiftBar
- 📝 **Detaillierte Protokollierung** aller Batterieaktivitäten
- 🔄 **Energieeffizient** mit 5-Minuten-Überwachungsintervall

### 🔊 Sprachansagen

- **Ladegerät angeschlossen**: "Ladegerät angeschlossen"
- **Ladegerät getrennt**: "Ladegerät getrennt"
- **≤25% Batterie**: "Batterie niedrig: X Prozent" (einmalig)
- **≤15% Batterie**: "Batterie kritisch: X Prozent" (alle 5 Minuten)

### 🎨 Menüleisten-Anzeige

- 🟢 **Grün** (≥50%): Batterie gut
- 🔵 **Blau** (≥28%): Batterie normal  
- 🟡 **Orange** (≥18%): Batterie niedrig
- 🔴 **Rot** (<18%): Batterie kritisch

### 📋 Voraussetzungen

- **macOS** (getestet auf macOS 14.6+)
- **Homebrew** (wird automatisch installiert falls nicht vorhanden)
- **Administratorrechte** für die Installation

### 🚀 Installation

1. **Repository klonen oder Script herunterladen**:
   ```bash
   curl -O https://raw.githubusercontent.com/[username]/MacBatteryVoice/main/setup_battery_menu.sh
   ```

2. **Script ausführbar machen**:
   ```bash
   chmod +x setup_battery_menu.sh
   ```

3. **Installation starten**:
   ```bash
   ./setup_battery_menu.sh
   ```

Das Script installiert automatisch:
- ✅ Homebrew (falls nicht vorhanden)
- ✅ `terminal-notifier` für macOS-Benachrichtigungen
- ✅ `SwiftBar` für die Menüleisten-Anzeige
- ✅ LaunchAgents für automatischen Start
- ✅ Batterie-Überwachungsdienst

### 📁 Installierte Komponenten

```
~/Library/Application Support/SwiftBar/Plugins/battery-raw.1m.sh    # Menüleisten-Plugin
~/.local/battery/battery_notify.sh                                 # Überwachungsdienst
~/Library/LaunchAgents/com.user.battery.plist                     # Auto-Start Batterie
~/Library/LaunchAgents/com.user.swiftbar.plist                    # Auto-Start SwiftBar
~/Library/Logs/com.user.battery.log                               # Protokolldatei
```

### 🔧 Konfiguration

Das System läuft nach der Installation automatisch. Alle Einstellungen befinden sich im Script:

- **Überwachungsintervall**: 5 Minuten (energieeffizient)
- **Kritische Ansagen**: Wiederholung alle 5 Minuten bei ≤15%
- **Protokollierung**: Aktiviert (deaktivierbar mit `LOG_ENABLE=0`)

### 🛠️ Problembehandlung

#### Services prüfen:
```bash
launchctl list | grep com.user
```

#### Logs anzeigen:
```bash
tail -f ~/Library/Logs/com.user.battery.log
```

#### Services neu starten:
```bash
launchctl unload ~/Library/LaunchAgents/com.user.*.plist
launchctl load ~/Library/LaunchAgents/com.user.*.plist
```

#### Deinstallation:
```bash
killall SwiftBar
launchctl unload ~/Library/LaunchAgents/com.user.*.plist
rm ~/Library/LaunchAgents/com.user.*.plist
rm -rf ~/.local/battery/
rm ~/Library/Application\ Support/SwiftBar/Plugins/battery-raw*.sh
```

### 💡 Technische Details

- **Batterieabfrage**: Verwendet `ioreg` für präzise, ungerundete Werte
- **Energieverbrauch**: <1 Wake-up/Sekunde (Apple-konform)
- **Systemintegration**: Native LaunchAgents für Autostart
- **Sprachausgabe**: macOS `say` Kommando mit deutscher Sprache

---

## 🇬🇧 English

**MacBatteryVoice** is an intelligent battery monitoring system for macOS with German voice announcements and precise battery level display in the menu bar.

### ✨ Features

- 🎯 **Precise battery values** from `ioreg` (not rounded system values)
- 🗣️ **German voice announcements** for all battery events
- 🔌 **Smart notifications** for charger connect/disconnect
- ⚠️ **Multi-level warnings** for low battery states
- 📊 **Color-coded menu bar display** via SwiftBar
- 📝 **Detailed logging** of all battery activities
- 🔄 **Energy efficient** with 5-minute monitoring interval

### 🔊 Voice Announcements

- **Charger connected**: "Ladegerät angeschlossen"
- **Charger disconnected**: "Ladegerät getrennt"
- **≤25% battery**: "Batterie niedrig: X Prozent" (once)
- **≤15% battery**: "Batterie kritisch: X Prozent" (every 5 minutes)

### 🎨 Menu Bar Display

- 🟢 **Green** (≥50%): Battery good
- 🔵 **Blue** (≥28%): Battery normal  
- 🟡 **Orange** (≥18%): Battery low
- 🔴 **Red** (<18%): Battery critical

### 📋 Requirements

- **macOS** (tested on macOS 14.6+)
- **Homebrew** (automatically installed if missing)
- **Administrator rights** for installation

### 🚀 Installation

1. **Clone repository or download script**:
   ```bash
   curl -O https://raw.githubusercontent.com/[username]/MacBatteryVoice/main/setup_battery_menu.sh
   ```

2. **Make script executable**:
   ```bash
   chmod +x setup_battery_menu.sh
   ```

3. **Run installation**:
   ```bash
   ./setup_battery_menu.sh
   ```

The script automatically installs:
- ✅ Homebrew (if not present)
- ✅ `terminal-notifier` for macOS notifications
- ✅ `SwiftBar` for menu bar display
- ✅ LaunchAgents for automatic startup
- ✅ Battery monitoring service

### 📁 Installed Components

```
~/Library/Application Support/SwiftBar/Plugins/battery-raw.1m.sh    # Menu bar plugin
~/.local/battery/battery_notify.sh                                 # Monitoring service
~/Library/LaunchAgents/com.user.battery.plist                     # Auto-start battery
~/Library/LaunchAgents/com.user.swiftbar.plist                    # Auto-start SwiftBar
~/Library/Logs/com.user.battery.log                               # Log file
```

### 🔧 Configuration

The system runs automatically after installation. All settings are in the script:

- **Monitoring interval**: 5 minutes (energy efficient)
- **Critical announcements**: Repeat every 5 minutes at ≤15%
- **Logging**: Enabled (disable with `LOG_ENABLE=0`)

### 🛠️ Troubleshooting

#### Check services:
```bash
launchctl list | grep com.user
```

#### View logs:
```bash
tail -f ~/Library/Logs/com.user.battery.log
```

#### Restart services:
```bash
launchctl unload ~/Library/LaunchAgents/com.user.*.plist
launchctl load ~/Library/LaunchAgents/com.user.*.plist
```

#### Uninstallation:
```bash
killall SwiftBar
launchctl unload ~/Library/LaunchAgents/com.user.*.plist
rm ~/Library/LaunchAgents/com.user.*.plist
rm -rf ~/.local/battery/
rm ~/Library/Application\ Support/SwiftBar/Plugins/battery-raw*.sh
```

### 💡 Technical Details

- **Battery query**: Uses `ioreg` for precise, unrounded values
- **Power consumption**: <1 wake-up/second (Apple compliant)
- **System integration**: Native LaunchAgents for autostart
- **Voice output**: macOS `say` command with German language

---

## 📄 License

MIT License - see LICENSE file for details.

## 🤝 Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues.

## ⭐ Support

If this project helps you, please give it a star! ⭐

---

*Made with ❤️ for macOS users who want smart battery monitoring with German voice feedback.*