# ShivaOS 45 — Image immuable bootc (AMD/Intel et NVIDIA via BASE_IMAGE)
# Sans Shiva AI · Noyau Fedora · Gaming, Manettes & ShivaOS Live intégrés

ARG BASE_IMAGE=quay.io/fedora/fedora-kinoite:45
FROM ${BASE_IMAGE}

ARG FEDORA_VER=45
ARG EDITION=AMD/Intel

# 1. Dépôts RPM Fusion (si pas déjà présents sur la base)
RUN dnf install -y \
      "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_VER}.noarch.rpm" \
      "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_VER}.noarch.rpm" \
    || true \
    && dnf clean all

# 2. Gaming, pilotes Vulkan/Mesa, manettes, périphériques et outils
RUN dnf install -y --skip-unavailable --skip-broken \
      steam \
      lutris \
      gamescope \
      gamemode \
      mangohud \
      goverlay \
      wine \
      winetricks \
      distrobox \
      mesa-vulkan-drivers \
      mesa-vulkan-drivers.i686 \
      vulkan-tools \
      bluez \
      bluez-tools \
      evtest \
      SDL2 \
      hidapi \
      steam-devices \
      openrgb \
      piper \
      solaar \
      btop \
      nvtop \
      fastfetch \
    && (dnf swap -y ffmpeg-free ffmpeg --allowerasing || true) \
    && (dnf swap -y mesa-va-drivers mesa-va-drivers-freeworld --allowerasing || true) \
    && (dnf swap -y mesa-vdpau-drivers mesa-vdpau-drivers-freeworld --allowerasing || true) \
    && dnf clean all

# 3. COPR manettes avancées (optionnel / tolérant si build 45 pas encore prêt)
RUN (dnf copr enable -y atim/xpadneo && dnf install -y xpadneo || true) \
    && (dnf copr enable -y trixieua/dualsensectl && dnf install -y dualsensectl || true) \
    && dnf clean all

# 4. Commandes ShivaOS intégrées (Live opt-in + Kernel Manager graphique)
COPY scripts/shivaos-live.sh /usr/bin/shivaos-live
COPY scripts/shivaos-kernel-gui.sh /usr/bin/shivaos-kernel-gui
RUN chmod 0755 /usr/bin/shivaos-live /usr/bin/shivaos-kernel-gui

# 5. Optimisations système & configs ShivaOS 45
COPY configs/99-gaming.conf /usr/lib/sysctl.d/99-shivaos-gaming.conf
COPY configs/kcm-about-distrorc /etc/xdg/kcm-about-distrorc
COPY configs/shivaos-logo.jpg /usr/share/pixmaps/shivaos-logo.jpg
COPY configs/shivaos-wallpaper.jpg /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg

# Configs par défaut pour les nouveaux profils (/etc/skel)
RUN mkdir -p /etc/skel/.config/MangoHud /etc/skel/.config/fastfetch /etc/skel/.local/share/icons /etc/skel/Desktop
COPY configs/MangoHud.conf /etc/skel/.config/MangoHud/MangoHud.conf
COPY configs/fastfetch.jsonc /etc/skel/.config/fastfetch/config.jsonc
COPY configs/shivaos-logo.jpg /etc/skel/.local/share/icons/shivaos-logo.jpg

# 6. Raccourcis système + Discord sur le bureau des nouveaux profils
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
Icon=internet-chat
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

RUN cp /usr/share/applications/shivaos-discord.desktop /etc/skel/Desktop/ShivaOS-Discord.desktop \
    && chmod +x /etc/skel/Desktop/ShivaOS-Discord.desktop

# 7. Services utiles & boot graphique garanti (KDE Plasma 6)
RUN systemctl enable bluetooth.service fstrim.timer || true
RUN systemctl set-default graphical.target || true
RUN systemctl enable sddm.service || systemctl enable plasma-login-manager.service || true

# Auto-application légère au 1er login KDE (Breeze Dark + fond d'écran ShivaOS 45)
RUN mkdir -p /etc/skel/.config/autostart
RUN cat > /usr/bin/shivaos-firstboot-kde <<'EOF'
#!/usr/bin/env bash
STAMP="${HOME}/.config/.shivaos-45-applied"
[ -f "$STAMP" ] && exit 0
if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
  plasma-apply-colorscheme BreezeDark || true
fi
if command -v plasma-apply-wallpaperimage >/dev/null 2>&1 && [ -f /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg ]; then
  plasma-apply-wallpaperimage /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg || true
fi
mkdir -p "${HOME}/.config"
touch "$STAMP"
EOF
RUN chmod 0755 /usr/bin/shivaos-firstboot-kde
RUN cat > /etc/skel/.config/autostart/shivaos-firstboot-kde.desktop <<'EOF'
[Desktop Entry]
Name=ShivaOS First Boot Setup
Exec=/usr/bin/shivaos-firstboot-kde
Type=Application
Terminal=false
OnlyShowIn=KDE;
EOF

# 8. Identité ShivaOS 45 dans /etc/os-release (ID=fedora conservé pour compatibilité)
RUN sed -i \
      -e 's/^NAME=.*/NAME="ShivaOS"/' \
      -e "s/^PRETTY_NAME=.*/PRETTY_NAME=\"ShivaOS ${FEDORA_VER} (${EDITION})\"/" \
      -e 's|^HOME_URL=.*|HOME_URL="https://shivaos.com/"|' \
      /etc/os-release

# 9. Validation bootc & nettoyage
RUN bootc container lint || true
RUN rm -rf /tmp/* /var/cache/* && ostree container commit || true
