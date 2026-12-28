#!/usr/bin/env bash
set -euo pipefail

# ShivaOS 45 Portal — Assistant graphique tout-en-un (kdialog, zéro terminal requis)

if ! command -v kdialog >/dev/null 2>&1; then
  echo "kdialog est requis pour ShivaOS Portal."
  exit 1
fi

TITLE="ShivaOS 45 — Portal"

while true; do
  CHOICE="$(kdialog --title "$TITLE" --menu "Bienvenue sur ShivaOS 45\nQue veux-tu installer ou lancer ?" \
    "apps" "Installer le pack Gaming Flatpak (Heroic, Bottles, ProtonUp-Qt, OBS, Vesktop, RetroArch, Prism)" \
    "streaming" "Installer le pack Streaming (OBS Studio, Vesktop, Moonlight, Chiaki-ng, Chatterino)" \
    "battlenet" "Installer Battle.net (via Lutris)" \
    "kernel" "ShivaOS Kernel Manager (CachyOS BORE / officiel)" \
    "live" "Activer ShivaOS Live (pseudo + jeu auto + Twitch)" \
    "livestop" "Désactiver ShivaOS Live" \
    "update" "Mettre à jour ShivaOS 45 (bootc upgrade)" \
    "rollback" "Revenir à la version précédente (bootc rollback)" \
    "wiki" "Ouvrir le Wiki (shivaos.com/wiki.html)" \
    "discord" "Rejoindre Discord ShivaOS" \
    2>/dev/null || true)"

  [ -z "${CHOICE}" ] && exit 0

  case "$CHOICE" in
    apps)
      kdialog --title "$TITLE" --yesno "Installer depuis Flathub :\n\n• Heroic Games Launcher (Epic / GOG / Amazon)\n• Bottles\n• ProtonUp-Qt (GE-Proton)\n• RetroArch (Émulation)\n• Vesktop (Discord Wayland)\n• OBS Studio\n• Prism Launcher (Minecraft)\n\nContinuer ?" || continue
      kdialog --title "$TITLE" --passivepopup "Installation du pack Gaming ShivaOS 45 en cours..." 10 || true
      flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
      if flatpak install -y flathub \
        com.heroicgameslauncher.hgl \
        com.usebottles.bottles \
        net.davidotek.pupgui2 \
        org.libretro.RetroArch \
        dev.vencord.Vesktop \
        com.obsproject.Studio \
        org.prismlauncher.PrismLauncher; then
        kdialog --title "$TITLE" --msgbox "Pack Gaming ShivaOS 45 installé !"
      else
        kdialog --title "$TITLE" --error "Certaines applications n'ont pas pu être installées. Vérifie ta connexion Internet."
      fi
      ;;

    streaming)
      kdialog --title "$TITLE" --yesno "Installer le pack Streaming depuis Flathub :\n\n• OBS Studio (capture & stream Twitch/YouTube)\n• Vesktop (Discord fluide sur Wayland)\n• Moonlight (streaming PC local)\n• Chiaki-ng (PlayStation Remote Play)\n• Chatterino (chat Twitch)\n\nContinuer ?" || continue
      kdialog --title "$TITLE" --passivepopup "Installation du pack Streaming en cours..." 10 || true
      flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
      if flatpak install -y flathub \
        com.obsproject.Studio \
        dev.vencord.Vesktop \
        com.moonlight_stream.Moonlight \
        io.github.streetpea.Chiaki4deck \
        com.chatterino.chatterino; then
        kdialog --title "$TITLE" --msgbox "Pack Streaming ShivaOS 45 installé !"
      else
        kdialog --title "$TITLE" --error "Certaines applications de streaming n'ont pas pu être installées."
      fi
      ;;

    battlenet)
      lutris lutris:install/battlenet >/dev/null 2>&1 &
      kdialog --title "$TITLE" --passivepopup "Ouverture de l'installeur Battle.net dans Lutris..." 5 || true
      ;;

    kernel)
      /usr/bin/shivaos-kernel-gui || true
      ;;

    live)
      if command -v konsole >/dev/null 2>&1; then
        konsole -e /usr/bin/shivaos-live &
      else
        kdialog --title "$TITLE" --error "Konsole introuvable."
      fi
      ;;

    livestop)
      /usr/bin/shivaos-live --stop || true
      kdialog --title "$TITLE" --passivepopup "Statut ShivaOS Live désactivé." 4 || true
      ;;

    update)
      kdialog --title "$TITLE" --passivepopup "Recherche de mise à jour ShivaOS 45..." 6 || true
      if pkexec bootc upgrade; then
        if kdialog --title "$TITLE" --yesno "Mise à jour prête ! Redémarrer maintenant pour l'appliquer ?"; then
          systemctl reboot
        fi
      else
        kdialog --title "$TITLE" --error "Échec de la mise à jour (ou aucune mise à jour disponible)."
      fi
      ;;

    rollback)
      kdialog --title "$TITLE" --yesno "Revenir au déploiement précédent de ShivaOS ?" || continue
      if pkexec bootc rollback; then
        if kdialog --title "$TITLE" --yesno "Rollback prêt ! Redémarrer maintenant ?"; then
          systemctl reboot
        fi
      else
        kdialog --title "$TITLE" --error "Impossible d'effectuer le rollback."
      fi
      ;;

    wiki)
      xdg-open https://shivaos.com/wiki.html >/dev/null 2>&1 &
      ;;

    discord)
      xdg-open https://discord.gg/GcjZeYh77C >/dev/null 2>&1 &
      ;;
  esac
done
