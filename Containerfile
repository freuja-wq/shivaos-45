# ShivaOS 45 (AMD/Intel) — Image immuable bootc basée sur Bazzite (Fedora 45 KDE Plasma 6)
# Inclut déjà : KDE Plasma 6 complet, SDDM, Konsole, Dolphin, Steam, Lutris, Gamescope,
# GameMode, MangoHud, Wine, manettes (xpadneo/xone/DualSense), Vulkan/Mesa & codecs.

FROM ghcr.io/ublue-os/bazzite:stable

ARG FEDORA_VER=45
ARG EDITION="KDE Gaming"

# 1. Commandes ShivaOS intégrées (Portal + Live opt-in + Kernel Manager graphique)
COPY scripts/shivaos-portal.sh /usr/bin/shivaos-portal
COPY scripts/shivaos-live.sh /usr/bin/shivaos-live
COPY scripts/shivaos-kernel-gui.sh /usr/bin/shivaos-kernel-gui
RUN chmod 0755 /usr/bin/shivaos-portal /usr/bin/shivaos-live /usr/bin/shivaos-kernel-gui

# 2. Optimisations système & configs ShivaOS 45
COPY configs/99-gaming.conf /usr/lib/sysctl.d/99-shivaos-gaming.conf
COPY configs/kcm-about-distrorc /etc/xdg/kcm-about-distrorc
COPY configs/shivaos-logo.jpg /usr/share/pixmaps/shivaos-logo.jpg
COPY configs/shivaos-plymouth.png /usr/share/pixmaps/shivaos-plymouth.png
COPY configs/shivaos-wallpaper.jpg /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg

# Remplace le logo Plymouth de boot par le logo S ShivaOS 45 + régénère l'initramfs
RUN for f in /usr/share/plymouth/themes/spinner/watermark.png /usr/share/plymouth/themes/bazzite/watermark.png; do \
      [ -f "$f" ] && cp /usr/share/pixmaps/shivaos-plymouth.png "$f" || true; \
    done \
    && KVER="$(ls /usr/lib/modules 2>/dev/null | sort -V | tail -n 1)" \
    && if [ -n "$KVER" ] && command -v dracut >/dev/null 2>&1; then \
         dracut --no-hostonly --kver "$KVER" --reproducible --zstd -f "/usr/lib/modules/${KVER}/initramfs.img" || true; \
       fi

# Configs par défaut pour les nouveaux profils (/etc/skel)
RUN mkdir -p /etc/skel/.config/MangoHud /etc/skel/.config/fastfetch /etc/skel/.local/share/icons /etc/skel/Desktop
COPY configs/MangoHud.conf /etc/skel/.config/MangoHud/MangoHud.conf
COPY configs/fastfetch.jsonc /etc/skel/.config/fastfetch/config.jsonc
COPY configs/shivaos-logo.jpg /etc/skel/.local/share/icons/shivaos-logo.jpg

# 3. Raccourcis système + Discord sur le bureau des nouveaux profils
RUN cat > /usr/share/applications/shivaos-install-battlenet.desktop <<'EOF'
[Desktop Entry]
Name=Installer Battle.net (Lutris)
Comment=Lance l'installation officielle de Battle.net via Lutris
Exec=lutris lutris:install/battlenet
Icon=lutris
Terminal=false
Type=Application
Categories=Game;
EOF

RUN cat > /usr/share/applications/shivaos-discord.desktop <<'EOF'
[Desktop Entry]
Name=ShivaOS Discord
Comment=Rejoindre la communauté Discord ShivaOS
Exec=xdg-open https://discord.gg/GcjZeYh77C
Icon=/usr/share/pixmaps/shivaos-logo.jpg
Terminal=false
Type=Application
Categories=Network;
EOF

RUN cat > /usr/share/applications/shivaos-kernel.desktop <<'EOF'
[Desktop Entry]
Name=ShivaOS Kernel Manager
Comment=Choisir entre le noyau officiel ShivaOS et CachyOS (BORE)
Exec=/usr/bin/shivaos-kernel-gui
Icon=/usr/share/pixmaps/shivaos-logo.jpg
Terminal=false
Type=Application
Categories=System;Settings;
EOF

RUN cat > /usr/share/applications/shivaos-portal.desktop <<'EOF'
[Desktop Entry]
Name=ShivaOS Portal
Comment=Installer les apps gaming, Battle.net, kernel custom et mises à jour ShivaOS 45
Exec=/usr/bin/shivaos-portal
Icon=/usr/share/pixmaps/shivaos-logo.jpg
Terminal=false
Type=Application
Categories=System;Game;
EOF

# Masquer les raccourcis Bazzite/Universal Blue dans le menu
RUN for f in /usr/share/applications/*bazzite-portal*.desktop /usr/share/applications/*discourse*.desktop /usr/share/applications/*yafti*.desktop; do \
      if [ -f "$f" ]; then \
        grep -q '^NoDisplay=' "$f" && sed -i 's/^NoDisplay=.*/NoDisplay=true/' "$f" || echo 'NoDisplay=true' >> "$f"; \
      fi; \
    done

RUN cp /usr/share/applications/shivaos-discord.desktop /etc/skel/Desktop/ShivaOS-Discord.desktop \
    && chmod +x /etc/skel/Desktop/ShivaOS-Discord.desktop

# 4. Boot graphique garanti (plasmalogin / Fedora 45 KDE Plasma 6)
RUN systemctl set-default graphical.target || true
RUN systemctl enable plasmalogin.service || systemctl enable sddm.service || true

# 4b. Nettoyage visuel Bazzite (annonces, fond d'écran, login plasmalogin, icônes Start/logo, splash KDE)
RUN rm -f /etc/xdg/autostart/*announcement*.desktop /etc/xdg/autostart/*bazzite*.desktop /etc/xdg/autostart/*fcitx*.desktop 2>/dev/null || true
RUN find /usr/share/wallpapers /usr/share/sddm /usr/share/plasmalogin -iname "*bazzite*" -type f \( -name "*.png" -o -name "*.jpg" -o -name "*.jxl" \) \
      -exec sh -c 'cp /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg "$1"' _ {} \; 2>/dev/null || true
RUN find /usr/share/icons /usr/share/plasma -iname "*bazzite*" -type f -name "*.png" \
      -exec sh -c 'cp /usr/share/pixmaps/shivaos-plymouth.png "$1"' _ {} \; 2>/dev/null || true
RUN find /usr/share/plasma/look-and-feel -path "*splash*" -type f -name "*.png" \
      -exec sh -c 'cp /usr/share/pixmaps/shivaos-plymouth.png "$1"' _ {} \; 2>/dev/null || true

# Auto-application au 1er login (pour NOUVEAUX ET EXISTANTS utilisateurs via /etc/xdg/autostart)
RUN mkdir -p /etc/xdg/autostart
RUN cat > /usr/bin/shivaos-firstboot-kde <<'EOF'
#!/usr/bin/env bash
STAMP="${HOME}/.config/.shivaos-45-branded-v3"
[ -f "$STAMP" ] && exit 0
if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
  plasma-apply-colorscheme BreezeDark || true
fi
if command -v plasma-apply-wallpaperimage >/dev/null 2>&1 && [ -f /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg ]; then
  plasma-apply-wallpaperimage /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg || true
fi
# Met à jour le raccourci Discord avec le logo S
DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || echo "${HOME}/Desktop")"
if [ -d "$DESKTOP_DIR" ] && [ -f /usr/share/applications/shivaos-discord.desktop ]; then
  cp /usr/share/applications/shivaos-discord.desktop "${DESKTOP_DIR}/ShivaOS-Discord.desktop" || true
  chmod +x "${DESKTOP_DIR}/ShivaOS-Discord.desktop" || true
fi
# Remplace aussi l'icône du bouton Menu Démarrer (Kickoff) par le logo S ShivaOS
if command -v qdbus6 >/dev/null 2>&1; then
  qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
    panels().forEach(p => p.widgets().forEach(w => {
      if (w.type === "org.kde.plasma.kickoff") {
        w.currentConfigGroup = ["General"];
        w.writeConfig("icon", "/usr/share/pixmaps/shivaos-plymouth.png");
        w.reloadConfig();
      }
    }));
  ' >/dev/null 2>&1 || true
fi
mkdir -p "${HOME}/.config"
touch "$STAMP"
EOF
RUN chmod 0755 /usr/bin/shivaos-firstboot-kde
RUN cat > /etc/xdg/autostart/shivaos-firstboot-kde.desktop <<'EOF'
[Desktop Entry]
Name=ShivaOS First Boot Setup
Exec=/usr/bin/shivaos-firstboot-kde
Type=Application
Terminal=false
OnlyShowIn=KDE;
EOF

# 5. Suppression du branding terminal Bazzite & identité complète ShivaOS 45
RUN rm -f /etc/profile.d/user-motd.sh /etc/profile.d/bazzite-neofetch.sh /etc/motd.d/boot-status || true
COPY scripts/shivaos-motd.sh /etc/profile.d/shivaos-motd.sh
RUN chmod 0644 /etc/profile.d/shivaos-motd.sh && : > /etc/motd

# Renomme les entrées GRUB BLS ("Bazzite" -> "ShivaOS 45")
RUN cat > /etc/systemd/system/shivaos-grub-brand.service <<'EOF'
[Unit]
Description=Renomme les entrees GRUB en ShivaOS 45
ConditionPathExists=/boot/loader/entries

[Service]
Type=oneshot
ExecStart=/bin/sh -c "sed -i 's/^title Bazzite/title ShivaOS 45/' /boot/loader/entries/*.conf 2>/dev/null || true"

[Install]
WantedBy=multi-user.target
EOF
RUN systemctl enable shivaos-grub-brand.service || true
RUN sed -i \
      -e 's/^ID=.*/ID=fedora/' \
      -e 's/^NAME=.*/NAME="ShivaOS"/' \
      -e "s/^PRETTY_NAME=.*/PRETTY_NAME=\"ShivaOS ${FEDORA_VER} (${EDITION})\"/" \
      -e 's/^DEFAULT_HOSTNAME=.*/DEFAULT_HOSTNAME="shivaos"/' \
      -e 's/^LOGO=.*/LOGO=shivaos-logo/' \
      -e 's|^HOME_URL=.*|HOME_URL="https://shivaos.com/"|' \
      -e 's|^SUPPORT_URL=.*|SUPPORT_URL="https://discord.gg/GcjZeYh77C"|' \
      -e 's|^BUG_REPORT_URL=.*|BUG_REPORT_URL="https://github.com/freuja-wq/shivaos-45/issues"|' \
      /etc/os-release

# 6. Nettoyage
RUN rm -rf /tmp/* /var/cache/* && ostree container commit || true
