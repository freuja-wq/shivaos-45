# ShivaOS 45 — Image immuable bootc basée sur Fedora 45 Kinoite (KDE Plasma 6)
# Sans Shiva AI · Noyau officiel Fedora · Gaming & Manettes prêts au premier boot

FROM quay.io/fedora/fedora-kinoite:45

ARG FEDORA_VER=45

# 1. Dépôts RPM Fusion (free & nonfree)
RUN dnf install -y \
      "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_VER}.noarch.rpm" \
      "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_VER}.noarch.rpm" \
    && dnf clean all

# 2. Gaming, pilotes AMD/Intel/Vulkan, manettes, périphériques et outils
RUN dnf install -y \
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
    && dnf swap -y ffmpeg-free ffmpeg --allowerasing || true \
    && dnf swap -y mesa-va-drivers mesa-va-drivers-freeworld --allowerasing || true \
    && dnf swap -y mesa-vdpau-drivers mesa-vdpau-drivers-freeworld --allowerasing || true \
    && dnf clean all

# 3. COPR manettes avancées (optionnel / tolérant si build 45 pas encore prêt)
RUN (dnf copr enable -y atim/xpadneo && dnf install -y xpadneo || true) \
    && (dnf copr enable -y trixieua/dualsensectl && dnf install -y dualsensectl || true) \
    && dnf clean all

# 4. Optimisations système & configs ShivaOS 45
COPY configs/99-gaming.conf /usr/lib/sysctl.d/99-shivaos-gaming.conf
COPY configs/kcm-about-distrorc /etc/xdg/kcm-about-distrorc
COPY configs/shivaos-logo.jpg /usr/share/pixmaps/shivaos-logo.jpg
COPY configs/shivaos-wallpaper.jpg /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg

# Configs par défaut pour les nouveaux profils (/etc/skel)
RUN mkdir -p /etc/skel/.config/MangoHud /etc/skel/.config/fastfetch /etc/skel/.local/share/icons
COPY configs/MangoHud.conf /etc/skel/.config/MangoHud/MangoHud.conf
COPY configs/fastfetch.jsonc /etc/skel/.config/fastfetch/config.jsonc
COPY configs/shivaos-logo.jpg /etc/skel/.local/share/icons/shivaos-logo.jpg

# 5. Raccourcis système (dispos aussi pour les utilisateurs qui migrent de 44 -> 45)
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

# 6. Services utiles
RUN systemctl enable bluetooth.service fstrim.timer

# 7. Identité ShivaOS 45 dans /etc/os-release (ID=fedora conservé pour compatibilité)
RUN sed -i \
      -e 's/^NAME=.*/NAME="ShivaOS"/' \
      -e "s/^PRETTY_NAME=.*/PRETTY_NAME=\"ShivaOS ${FEDORA_VER} (KDE Plasma Gaming)\"/" \
      -e 's|^HOME_URL=.*|HOME_URL="https://shivaos.com/"|' \
      /etc/os-release

# 8. Validation bootc & nettoyage
RUN bootc container lint || true
RUN rm -rf /tmp/* /var/cache/* && ostree container commit || true
