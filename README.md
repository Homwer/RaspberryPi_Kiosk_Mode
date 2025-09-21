# Raspberry Pi Chromium Kiosk Setup

Dieses Repository enthält ein Bash-Skript, das einen Raspberry Pi als **Chromium Kiosk-System** einrichtet.  
Das Script wurde getestet auf:

- **Hardware:** Raspberry Pi 3  
- **Betriebssystem:** Raspberry Pi OS Lite 64-Bit (Debian Bookworm)  

---

## Voraussetzungen

1. **Raspberry Pi OS Lite 64-Bit** installieren.  
2. Mit `raspi-config` Autologin **zur Konsole** aktivieren.  
3. Für **LAN- oder WLAN-Verbindung** sorgen, damit Pakete installiert werden können.  
4. Zugriff als Benutzer `pi` (oder einen anderen Nutzer mit `sudo`-Rechten).  

---

## Was das Script macht

- Systemupdate (`apt-get update && apt-get upgrade`).  
- Installation nur der **minimal nötigen Pakete** (mit `--no-install-recommends`):
  - `xserver-xorg` + `x11-xserver-utils`
  - `lightdm` + `lightdm-gtk-greeter`
  - `openbox`
  - `dbus-user-session`
  - `chromium` oder `chromium-browser`
- Konfiguration von **LightDM**:
  - Autologin für den Nutzer `pi` (Standard, kann angepasst werden).
  - Openbox als Standard-Sitzung.
  - Mauszeiger wird deaktiviert (`-nocursor`).
- Erstellung einer **Openbox-Autostartdatei**:
  - Bildschirmschoner & Power-Management deaktiviert (`xset`).  
  - Chromium wird im **Kiosk-Modus** gestartet:
    - Vollbild, inkognito, keine Infobars, kein „Session crashed“-Dialog.  
    - URL wird beim Start des Scripts abgefragt und automatisch in die Konfig übernommen.  

Am Ende ist der Raspberry Pi so konfiguriert, dass er beim Booten automatisch in den **Chromium-Kiosk-Modus** startet.

---

## Installation

Script herunterladen, ausführbar machen und mit sudo-Rechten starten:

```bash
curl -o kiosksetup.sh https://raw.githubusercontent.com/Homwer/RaspberryPi_Kiosk_Mode/refs/heads/main/kiosk_setup.sh
chmod +x kiosksetup.sh
sudo ./kiosksetup.sh
