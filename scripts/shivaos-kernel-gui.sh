#!/usr/bin/env bash
set -euo pipefail

# ShivaOS Kernel Manager — Interface graphique KDE (kdialog), zéro terminal requis

if ! command -v kdialog >/dev/null 2>&1; then
  echo "kdialog est requis pour l'interface graphique."
  exit 1
fi

TITLE="ShivaOS 45 — Gestion du noyau"
CURRENT_KERNEL="$(uname -r)"
HAS_NVIDIA="non"
if lspci 2>/dev/null | grep -iE 'vga|3d|display' | grep -qi 'nvidia'; then
  HAS_NVIDIA="oui"
fi

CHOICE="$(kdialog --title "$TITLE" --menu "Noyau actif : ${CURRENT_KERNEL}\nGPU NVIDIA détecté : ${HAS_NVIDIA}\n\nQue veux-tu faire ?" \
  "cachyos" "Installer le noyau gaming CachyOS (BORE)" \
  "stock" "Revenir au noyau officiel ShivaOS" \
  "status" "Voir le noyau actif et l'état bootc" \
  2>/dev/null || true)"

case "${CHOICE}" in
  cachyos)
    if ! /lib64/ld-linux-x86-64.so.2 --help 2>/dev/null | grep -q 'x86-64-v3 (supported, searched)'; then
      kdialog --title "$TITLE" --error "Ton processeur ne supporte pas x86-64-v3 (requis par kernel-cachyos).\nReste sur le noyau officiel ShivaOS."
      exit 1
    fi

    WARN_MSG="Le noyau gaming CachyOS (BORE) va être installé via rpm-ostree.\n\n• Désactive Secure Boot si nécessaire.\n• Tu pourras toujours revenir au noyau officiel ici."
    if [ "$HAS_NVIDIA" = "oui" ]; then
      WARN_MSG="${WARN_MSG}\n\nAttention : GPU NVIDIA détecté. Un noyau tiers peut entrer en conflit avec le pilote NVIDIA signé."
    fi

    kdialog --title "$TITLE" --yesno "$WARN_MSG\n\nContinuer ?" || exit 0

    kdialog --title "$TITLE" --passivepopup "Installation de kernel-cachyos en cours..." 8 || true
    FEDORA_VER="$(rpm -E %fedora)"
    if pkexec bash -c "
      set -euo pipefail
      curl -fsSL 'https://copr.fedorainfracloud.org/coprs/bieszczaders/kernel-cachyos/repo/fedora-${FEDORA_VER}/bieszczaders-kernel-cachyos-fedora-${FEDORA_VER}.repo' -o /etc/yum.repos.d/cachyos.repo
      rpm-ostree override remove kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra --install kernel-cachyos
    "; then
      if kdialog --title "$TITLE" --yesno "Noyau CachyOS prêt ! Redémarrer maintenant pour l'appliquer ?"; then
        systemctl reboot
      fi
    else
      kdialog --title "$TITLE" --error "L'installation du noyau CachyOS a échoué.\nTon système actuel n'a pas été modifié."
      exit 1
    fi
    ;;

  stock)
    kdialog --title "$TITLE" --yesno "Revenir au noyau officiel fourni par ShivaOS 45 ?" || exit 0
    if pkexec bash -c "
      set -euo pipefail
      rm -f /etc/yum.repos.d/cachyos.repo
      rpm-ostree override reset kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra
    "; then
      if kdialog --title "$TITLE" --yesno "Retour au noyau officiel prêt ! Redémarrer maintenant ?"; then
        systemctl reboot
      fi
    else
      kdialog --title "$TITLE" --error "Impossible de réinitialiser le noyau (peut-être déjà sur le noyau officiel)."
      exit 1
    fi
    ;;

  status)
    INFO="Noyau actif : ${CURRENT_KERNEL}\nGPU NVIDIA : ${HAS_NVIDIA}\n\n$(bootc status 2>/dev/null | head -n 20 || rpm-ostree status 2>/dev/null | head -n 20 || true)"
    kdialog --title "$TITLE" --msgbox "$INFO"
    ;;
esac
