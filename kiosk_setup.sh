#!/usr/bin/env bash
set -euo pipefail

# ── Eingabe ────────────────────────────────────────────────────────────────────
read -r -p "Welche URL soll im Kiosk-Modus geöffnet werden? " KIOSK_URL
if [[ -z "${KIOSK_URL}" ]]; then
  echo "Fehler: Leere URL ist nicht erlaubt." >&2
  exit 1
fi

# Zielnutzer (Standard: pi)
TARGET_USER="${TARGET_USER:-pi}"

export DEBIAN_FRONTEND=noninteractive

# ── System aktualisieren ───────────────────────────────────────────────────────
apt-get update
apt-get upgrade -y

# ── Minimalpakete ohne Recommends ─────────────────────────────────────────────
# X-Server + Utilities
apt-get install -y --no-install-recommends \
  xserver-xorg x11-xserver-utils

# Display Manager + Greeter (Greeter explizit, da sonst oft nur empfohlen)
apt-get install -y --no-install-recommends \
  lightdm lightdm-gtk-greeter

# Leichter Window-Manager
apt-get install -y --no-install-recommends \
  openbox

# Saubere User-DBus-Session
apt-get install -y --no-install-recommends \
  dbus-user-session

# Chromium (Paketname variiert je nach Image)
if ! apt-get install -y --no-install-recommends chromium; then
  apt-get install -y --no-install-recommends chromium-browser
fi

# ── LightDM konfigurieren: Autologin + Openbox als Session ─────────────────────
mkdir -p /etc/lightdm/lightdm.conf.d

# Autologin für den Zielnutzer
cat >/etc/lightdm/lightdm.conf.d/50-autologin.conf <<EOF
[Seat:*]
autologin-user=${TARGET_USER}
autologin-user-timeout=0
greeter-session=lightdm-gtk-greeter
xserver-command = X -nocursor
EOF

# Openbox als Standard-Session
cat >/etc/lightdm/lightdm.conf.d/99-openbox.conf <<'EOF'
[Seat:*]
user-session=openbox
EOF

systemctl enable lightdm

# ── Openbox Autostart (systemweit, minimal) ────────────────────────────────────
mkdir -p /etc/xdg/openbox

cat >/etc/xdg/openbox/autostart <<'EOF'
# Screensaver/Blanking/DPMS aus
xset s off
xset s noblank
xset -dpms

# Chromium "unclean exit" Meldungen unterdrücken (falls Profile existieren)
CHROME_STATE="$HOME/.config/chromium/Local State"
CHROME_PREFS="$HOME/.config/chromium/Default/Preferences"
CHROMIUM_STATE="$HOME/.config/chromium-browser/Local State"
CHROMIUM_PREFS="$HOME/.config/chromium-browser/Default/Preferences"

sed -i 's/"exited_cleanly":false/"exited_cleanly":true/' "$CHROME_STATE" 2>/dev/null || true
sed -i 's/"exited_cleanly":false/"exited_cleanly":true/; s/"exit_type":"[^"]\+"/"exit_type":"Normal"/' "$CHROME_PREFS" 2>/dev/null || true

sed -i 's/"exited_cleanly":false/"exited_cleanly":true/' "$CHROMIUM_STATE" 2>/dev/null || true
sed -i 's/"exited_cleanly":false/"exited_cleanly":true/; s/"exit_type":"[^"]\+"/"exit_type":"Normal"/' "$CHROMIUM_PREFS" 2>/dev/null || true

# Browser-Binary ermitteln (chromium ODER chromium-browser)
BROWSER_BIN="$(command -v chromium || command -v chromium-browser || true)"
if [ -z "$BROWSER_BIN" ]; then
  xmessage "Chromium nicht gefunden – ist das Paket installiert?" || true
  exit 1
fi

# Chromium im Kiosk-Modus starten
"$BROWSER_BIN" \
  --no-first-run \
  --disable-sync \
  --enable-features=OverlayScrollbar \
  --lang=de \
  --kiosk \
  --incognito \
  --start-maximized \
  --disable-infobars \
  --disable-session-crashed-bubble \
  --disable-popup-blocking \
  --disable-logging \
  --disable-metrics \
  --disable-metrics-reporting \
  --disable-hang-monitor \
  --disable-plugins \
  --disable-prompt-on-repost \
  --window-position=0,0 \
  --user-data-dir=/tmp/browser \
  __KIOSK_URL_PLACEHOLDER__
EOF

# URL einsetzen
sed -i "s|__KIOSK_URL_PLACEHOLDER__|${KIOSK_URL}|g" /etc/xdg/openbox/autostart
systemctl enable lightdm
systemctl set-default graphical.target
systemctl restart lightdm
# ── Abschlussinfo ──────────────────────────────────────────────────────────────
echo
echo "Kiosk-Setup (minimal) abgeschlossen:"
echo "  • Autologin-User: ${TARGET_USER}"
echo "  • Session: Openbox (über LightDM)"
echo "  • Autostart: /etc/xdg/openbox/autostart"
echo "  • Kiosk-URL: ${KIOSK_URL}"
echo
echo "Neustart empfohlen:"
echo "  sudo reboot"
