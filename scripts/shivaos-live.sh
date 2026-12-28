#!/usr/bin/env bash
set -euo pipefail

ENDPOINT="https://shivaos.com/live.php"
CFG="${HOME}/.config/shivaos-live.conf"

mkdir -p "${HOME}/.config"

if [ "${1:-}" = "--stop" ]; then
  if [ -f "$CFG" ]; then
    # shellcheck disable=SC1090
    source "$CFG"
    curl -fsSL -X POST "$ENDPOINT" -H "Content-Type: application/json" \
      -d "{\"id\":\"${PLAYER_ID}\",\"name\":\"${PLAYER_NAME}\",\"stop\":true}" >/dev/null 2>&1 || true
    echo "Statut ShivaOS Live désactivé."
  fi
  exit 0
fi

if [ ! -f "$CFG" ]; then
  echo "=== ShivaOS Live (optionnel) ==="
  read -r -p "Ton pseudo affiché sur shivaos.com : " PLAYER_NAME
  read -r -p "Ta chaîne Twitch (optionnel, laisse vide sinon) : " TWITCH_NAME
  PLAYER_ID="$(cat /proc/sys/kernel/random/uuid 2>/dev/null || date +%s%N)"
  cat > "$CFG" <<EOF
PLAYER_ID="${PLAYER_ID}"
PLAYER_NAME="${PLAYER_NAME}"
TWITCH_NAME="${TWITCH_NAME}"
EOF
  echo "Config sauvegardée dans ${CFG}"
fi

# shellcheck disable=SC1090
source "$CFG"
OS_VER="$(grep -E '^VERSION_ID=' /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '"' || echo '45')"

send_ping() {
  local game="${1:-En ligne}"
  python3 - "$ENDPOINT" "$PLAYER_ID" "$PLAYER_NAME" "$game" "${TWITCH_NAME:-}" "$OS_VER" <<'PY'
import json, sys, urllib.request
url, pid, name, game, twitch, ver = sys.argv[1:7]
payload = {"id": pid, "name": name, "game": game, "twitch": twitch, "version": ver}
req = urllib.request.Request(
    url,
    data=json.dumps(payload).encode("utf-8"),
    headers={"Content-Type": "application/json", "User-Agent": "ShivaOS-Live/1"},
)
urllib.request.urlopen(req, timeout=10)
PY
}

if [ "${1:-}" = "--once" ]; then
  send_ping "${2:-En jeu}"
  echo "Ping envoyé."
  exit 0
fi

read -r -p "Jeu en cours (ex. Elden Ring, ou Entrée pour 'En ligne') : " CURRENT_GAME
CURRENT_GAME="${CURRENT_GAME:-En ligne}"
trap 'bash "$0" --stop >/dev/null 2>&1 || true; exit 0' INT TERM

echo "ShivaOS Live actif pour ${PLAYER_NAME} (${CURRENT_GAME}). Ctrl+C pour arrêter."
while true; do
  send_ping "$CURRENT_GAME" || true
  sleep 300
done
