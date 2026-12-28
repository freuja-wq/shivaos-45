#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== ShivaOS - Mise à jour régulière ==="

# 1. Mise à jour du dépôt local si c'est un repo Git
if [ -d "${SCRIPT_DIR}/.git" ] && command -v git >/dev/null 2>&1; then
  echo "-> Mise à jour du dépôt ShivaOS (git pull)..."
  git -C "${SCRIPT_DIR}" pull --ff-only || echo "WARN : git pull ignoré (modifications locales ?)."
fi

# 2. Mise à jour Fedora (noyau officiel, pilotes GPU, paquets RPM)
echo "-> Mise à jour des paquets système (dnf)..."
sudo dnf upgrade --refresh -y

# 3. Mise à jour Flatpak (Heroic, Bottles, ProtonUp-Qt, Flatseal...)
if command -v flatpak >/dev/null 2>&1; then
  echo "-> Mise à jour des applications Flatpak..."
  flatpak update -y
fi

# 4. Réapplication des configs sysctl si présentes
if [ -f "${SCRIPT_DIR}/configs/99-gaming.conf" ]; then
  sudo cp "${SCRIPT_DIR}/configs/99-gaming.conf" /etc/sysctl.d/99-gaming.conf
  sudo sysctl --system >/dev/null
fi

echo "=== Mise à jour terminée ! ==="
echo "Pense à redémarrer si un nouveau noyau ou pilote NVIDIA a été installé."

# 5. Vérifie si une nouvelle version majeure Fedora est validée par ShivaOS
CURRENT_VER="$(rpm -E %fedora)"
APPROVED_VER="$(curl -fsSL https://shivaos.com/config.json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("fedoraVersion",""))' 2>/dev/null || true)"
if [[ "$APPROVED_VER" =~ ^[0-9]+$ ]] && [ "$APPROVED_VER" -gt "$CURRENT_VER" ]; then
  echo ""
  echo "-> Nouvelle version majeure validée par ShivaOS disponible : Fedora ${APPROVED_VER} !"
  echo "   Lance ./upgrade-fedora.sh quand tu es prêt à migrer."
fi
