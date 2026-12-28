#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-}"

usage() {
  echo "Usage : ./switch-kernel.sh <cachyos|fedora>"
  echo "  cachyos : installe le noyau gaming CachyOS (BORE) via COPR (optionnel)"
  echo "  fedora  : retire le noyau CachyOS et revient au noyau officiel Fedora"
  exit 1
}

if [ "$MODE" != "cachyos" ] && [ "$MODE" != "fedora" ]; then
  usage
fi

if [ "$MODE" = "cachyos" ]; then
  echo "=== Vérification compatibilité CPU (x86-64-v3) ==="
  if ! /lib64/ld-linux-x86-64.so.2 --help 2>/dev/null | grep -q 'x86-64-v3 (supported, searched)'; then
    echo "ERREUR : ton CPU ne supporte pas x86-64-v3 (requis par kernel-cachyos)."
    echo "Reste sur le noyau officiel Fedora (ou teste kernel-cachyos-lts)."
    exit 1
  fi

  echo "=== Activation du COPR bieszczaders/kernel-cachyos ==="
  sudo dnf copr enable -y bieszczaders/kernel-cachyos

  echo "=== Installation du noyau CachyOS + headers ==="
  sudo dnf install -y kernel-cachyos kernel-cachyos-devel-matched

  echo "=== Configuration SELinux pour les modules noyau ==="
  sudo setsebool -P domain_kernel_load_modules on || true

  echo ""
  echo "Terminé ! Redémarre et choisis le noyau CachyOS dans GRUB."
  echo "INFO : si Secure Boot est activé, désactive-le ou signe le noyau (MOK)."
  echo "INFO : si tu as NVIDIA, vérifie que akmod-nvidia se compile après redémarrage."
  echo "Pour revenir en arrière : ./switch-kernel.sh fedora"
else
  echo "=== Retour au noyau officiel Fedora ==="
  sudo dnf remove -y kernel-cachyos kernel-cachyos-devel-matched || true
  sudo dnf copr disable -y bieszczaders/kernel-cachyos || true
  echo "Terminé ! Redémarre pour utiliser uniquement le noyau officiel Fedora."
fi
