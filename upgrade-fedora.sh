#!/usr/bin/env bash
set -euo pipefail

CONFIG_URL="https://shivaos.com/config.json"
MANUAL_VER="${1:-}"
CURRENT_VER="$(rpm -E %fedora)"

# Récupère la version Fedora validée par ShivaOS depuis shivaos.com/config.json
fetch_approved_version() {
  curl -fsSL "$CONFIG_URL" | python3 -c '
import json, sys
data = json.load(sys.stdin)
print(data.get("fedoraVersion", ""))
' 2>/dev/null || true
}

APPROVED_VER="$(fetch_approved_version)"

if [ -n "$MANUAL_VER" ]; then
  TARGET_VER="$MANUAL_VER"
  if [ -n "$APPROVED_VER" ] && [ "$TARGET_VER" != "$APPROVED_VER" ]; then
    echo "WARN : la version demandée (Fedora ${TARGET_VER}) diffère de la version validée par ShivaOS (Fedora ${APPROVED_VER})."
  fi
else
  if [ -z "$APPROVED_VER" ] || ! [[ "$APPROVED_VER" =~ ^[0-9]+$ ]]; then
    echo "Erreur : impossible de lire la version validée depuis ${CONFIG_URL}."
    echo "Tu peux forcer manuellement avec : ./upgrade-fedora.sh <version>"
    exit 1
  fi
  TARGET_VER="$APPROVED_VER"
fi

if ! [[ "$TARGET_VER" =~ ^[0-9]+$ ]]; then
  echo "Erreur : la version doit être un nombre (ex. 46)."
  exit 1
fi

if [ "$TARGET_VER" -le "$CURRENT_VER" ]; then
  echo "OK : tu es déjà sur Fedora ${CURRENT_VER} (dernière version validée par ShivaOS : Fedora ${APPROVED_VER:-$CURRENT_VER})."
  exit 0
fi

echo "============================================"
echo "  ShivaOS - Montée de version Fedora"
echo "  ${CURRENT_VER}  --->  ${TARGET_VER}"
if [ -n "$APPROVED_VER" ]; then
  echo "  Source : ${CONFIG_URL}"
fi
echo "============================================"

# Snapshot Btrfs si snapper est installé
if command -v snapper >/dev/null 2>&1; then
  echo "-> Création d'un snapshot Snapper de sécurité..."
  sudo snapper create --description "Pre-Fedora-${TARGET_VER} upgrade" || echo "WARN : impossible de créer le snapshot Snapper."
else
  echo "INFO : snapper n'est pas installé (pense à sauvegarder tes données importantes)."
fi

echo ""
echo "-> Mise à jour complète de Fedora ${CURRENT_VER} avant migration..."
sudo dnf upgrade --refresh -y

echo ""
echo "-> Téléchargement de Fedora ${TARGET_VER}..."
sudo dnf system-upgrade download --releasever="${TARGET_VER}" -y

echo ""
read -r -p "Téléchargement terminé. Redémarrer maintenant pour appliquer Fedora ${TARGET_VER} ? (o/N) " CONFIRM
if [[ "${CONFIRM}" =~ ^[oOyY]$ ]]; then
  sudo dnf system-upgrade reboot
else
  echo "Redémarrage annulé. Quand tu es prêt, lance : sudo dnf system-upgrade reboot"
fi
