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

detect_game() {
  python3 - <<'PY'
import re, subprocess

ps = subprocess.check_output(["ps", "-eo", "args"], text=True, errors="ignore")
ignore = {
    "SteamLinuxRuntime",
    "SteamLinuxRuntime_sniper",
    "SteamLinuxRuntime_soldier",
    "Steamworks Shared",
    "Proton",
    "Proton - Experimental",
    "Proton Hotfix",
}

for line in ps.splitlines():
    m = re.search(r"steamapps/common/([^/]+)/", line)
    if m:
        name = m.group(1).strip()
        if name and name not in ignore and not name.startswith("Proton "):
            print(name)
            raise SystemExit(0)

for pat, label in [
    (r"Battle\.net\.exe", "Battle.net"),
    (r"Heroic/Games/", "Heroic Game"),
]:
    if re.search(pat, ps, re.I):
        print(label)
        raise SystemExit(0)

print("En ligne")
PY
}

send_ping() {
  local game="$1"
  python3 - "$ENDPOINT" "$PLAYER_ID" "$PLAYER_NAME" "$game" "${TWITCH_NAME:-}" "$OS_VER" <<'PY'
import json, sys, urllib.request
url, pid, name, game, twitch, ver = sys.argv[1:7]
payload = {"id": pid, "name": name, "game": game, "twitch": twitch, "version": ver}
req = urllib.request.Request(
    url,
    data=json.dumps(payload).encode("utf-8"),
    headers={"Content-Type": "application/json", "User-Agent": "ShivaOS-Live/2"},
)
urllib.request.urlopen(req, timeout=10)
PY
}

if [ "${1:-}" = "--once" ]; then
  GAME="${2:-$(detect_game)}"
  send_ping "$GAME"
  echo "Ping envoyé : ${GAME}"
  exit 0
fi

MANUAL_GAME="${1:-}"
trap 'bash "$0" --stop >/dev/null 2>&1 || true; exit 0' INT TERM

echo "ShivaOS Live v2 actif pour ${PLAYER_NAME} (détection auto du jeu). Ctrl+C pour arrêter."
LAST_GAME=""
LAST_SENT=0
while true; do
  CURRENT_GAME="${MANUAL_GAME:-$(detect_game)}"
  NOW="$(date +%s)"
  if [ "$CURRENT_GAME" != "$LAST_GAME" ] || [ $((NOW - LAST_SENT)) -ge 240 ]; then
    send_ping "$CURRENT_GAME" || true
    echo "[$(date +%H:%M:%S)] Statut envoyé : ${CURRENT_GAME}"
    LAST_GAME="$CURRENT_GAME"
    LAST_SENT="$NOW"
  fi
  sleep 30
done
