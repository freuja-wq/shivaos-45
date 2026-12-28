#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "============================================"
echo "  ShivaOS - Installation Fedora (Mutable)"
echo "  Noyau officiel Fedora conservé"
echo "============================================"

echo ""
echo "=== 1. Mise à jour du système ==="
sudo dnf upgrade --refresh -y

echo ""
echo "=== 2. Activation de RPM Fusion (free & nonfree) ==="
FEDORA_VER="$(rpm -E %fedora)"
sudo dnf install -y \
  "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_VER}.noarch.rpm" \
  "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_VER}.noarch.rpm"

echo ""
echo "=== 3. Activation de Flathub ==="
sudo dnf install -y flatpak
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

echo ""
echo "=== 4. Sécurité & rollback Btrfs (Snapper + grub-btrfs) ==="
sudo dnf install -y snapper python3-dnf-plugin-snapper || true
if [ ! -f /etc/snapper/configs/root ]; then
  sudo snapper -c root create-config / || echo "WARN : config Snapper ignorée (vérifie que / est en Btrfs)."
fi
sudo dnf copr enable -y kylegospo/grub-btrfs || true
sudo dnf install -y grub-btrfs || true
sudo systemctl enable --now grub-btrfs.path || true

echo ""
echo "=== 5. Détection et installation des pilotes GPU ==="
GPU_LIST="$(lspci | grep -iE 'vga|3d|display' || true)"
echo "GPU détecté(s) :"
echo "${GPU_LIST:-Aucun GPU détecté via lspci}"

# Base Vulkan/Mesa (AMD, Intel et compatibilité 32-bit Steam/Proton)
sudo dnf install -y \
  mesa-vulkan-drivers \
  mesa-vulkan-drivers.i686 \
  vulkan-tools

# Codecs multimédias
sudo dnf swap -y ffmpeg-free ffmpeg --allowerasing || true

# AMD
if echo "$GPU_LIST" | grep -qiE 'amd|ati|radeon'; then
  echo "-> GPU AMD détecté : support matériel vidéo (VA-API / VDPAU)..."
  sudo dnf swap -y mesa-va-drivers mesa-va-drivers-freeworld --allowerasing || true
  sudo dnf swap -y mesa-vdpau-drivers mesa-vdpau-drivers-freeworld --allowerasing || true
fi

# NVIDIA
if echo "$GPU_LIST" | grep -qi 'nvidia'; then
  echo "-> GPU NVIDIA détecté : installation des pilotes propriétaires..."
  sudo dnf install -y \
    akmod-nvidia \
    xorg-x11-drv-nvidia-cuda \
    xorg-x11-drv-nvidia-libs.i686 \
    nvidia-vaapi-driver

  echo "-> Compilation du module noyau NVIDIA (patiente jusqu'à la fin)..."
  sudo akmods --force || true
  echo "INFO : si Secure Boot est activé dans le BIOS, désactive-le ou signe le module MOK."
fi

echo ""
echo "=== 6. Stack Gaming, Launchers, Émulation & Communauté ==="
sudo dnf install -y \
  steam \
  lutris \
  gamescope \
  gamemode \
  mangohud \
  goverlay \
  wine \
  winetricks \
  distrobox \
  btop \
  nvtop \
  fastfetch

flatpak install -y flathub \
  com.heroicgameslauncher.hgl \
  net.davidotek.pupgui2 \
  com.github.tchx84.Flatseal \
  com.usebottles.bottles \
  org.libretro.RetroArch \
  dev.vencord.Vesktop \
  com.obsproject.Studio \
  org.prismlauncher.PrismLauncher

# Raccourci 1-clic pour installer Battle.net via Lutris (sans redistribuer le binaire Blizzard)
mkdir -p "${HOME}/.local/share/applications"
cat > "${HOME}/.local/share/applications/shivaos-install-battlenet.desktop" <<'EOF'
[Desktop Entry]
Name=Installer Battle.net (Lutris)
Comment=Lance l'installation officielle de Battle.net via Lutris
Exec=lutris lutris:install/battlenet
Icon=lutris
Terminal=false
Type=Application
Categories=Game;
EOF

# Raccourci Discord ShivaOS sur le bureau
DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || echo "${HOME}/Desktop")"
mkdir -p "${DESKTOP_DIR}"
cat > "${DESKTOP_DIR}/ShivaOS-Discord.desktop" <<'EOF'
[Desktop Entry]
Name=ShivaOS Discord
Comment=Rejoindre la communauté Discord ShivaOS
Exec=xdg-open https://discord.gg/GcjZeYh77C
Icon=internet-chat
Terminal=false
Type=Application
EOF
chmod +x "${DESKTOP_DIR}/ShivaOS-Discord.desktop"

echo ""
echo "=== 7. Manettes, Bluetooth & Périphériques ==="
sudo dnf install -y \
  bluez \
  bluez-tools \
  evtest \
  SDL2 \
  hidapi \
  openrgb \
  piper \
  solaar

sudo systemctl enable --now bluetooth
sudo dnf install -y steam-devices || true

# Manettes Xbox Bluetooth (xpadneo)
sudo dnf copr enable -y atim/xpadneo || true
sudo dnf install -y xpadneo || true

# Dongle USB sans fil Xbox (xone)
sudo dnf copr enable -y jackgreiner/xone-git || true
sudo dnf install -y xone lpf-xone-firmware || true
echo "INFO (dongle USB Xbox) : pour finaliser le firmware, lance :"
echo "  sudo lpf approve xone-firmware && sudo lpf build xone-firmware && sudo lpf install xone-firmware"

# PlayStation DualSense (dualsensectl)
sudo dnf copr enable -y trixieua/dualsensectl || true
sudo dnf install -y dualsensectl || true

echo ""
echo "=== 8. Dépôt COPR ShivaOS (si chroot disponible pour Fedora ${FEDORA_VER}) ==="
if curl -fsI "https://download.copr.fedorainfracloud.org/results/freuja/ShivaOs/fedora-${FEDORA_VER}-x86_64/" >/dev/null 2>&1; then
  sudo dnf copr enable -y freuja/ShivaOs || true
  sudo dnf install -y ananicy-cpp || true
  sudo systemctl enable --now ananicy-cpp || true
else
  echo "INFO : freuja/ShivaOs n'a pas encore de build fedora-${FEDORA_VER}-x86_64 (ignoré proprement)."
fi

echo ""
echo "=== 9. Identité complète ShivaOS, optimisations & configs ==="
BASE_CONFIG_URL="https://shivaos.com/fedora/configs"
CFG_TMP="$(mktemp -d)"
trap 'rm -rf "$CFG_TMP"' EXIT

get_cfg() {
  local name="$1"
  if [ -f "${SCRIPT_DIR}/configs/${name}" ]; then
    echo "${SCRIPT_DIR}/configs/${name}"
  elif curl -fsSL "${BASE_CONFIG_URL}/${name}" -o "${CFG_TMP}/${name}" 2>/dev/null; then
    echo "${CFG_TMP}/${name}"
  else
    echo ""
  fi
}

SYSCTL_CFG="$(get_cfg 99-gaming.conf)"
if [ -n "$SYSCTL_CFG" ]; then
  sudo cp "$SYSCTL_CFG" /etc/sysctl.d/99-gaming.conf
  sudo sysctl --system
fi

MANGO_CFG="$(get_cfg MangoHud.conf)"
if [ -n "$MANGO_CFG" ]; then
  mkdir -p "${HOME}/.config/MangoHud"
  cp "$MANGO_CFG" "${HOME}/.config/MangoHud/MangoHud.conf"
fi

FF_CFG="$(get_cfg fastfetch.jsonc)"
if [ -n "$FF_CFG" ]; then
  mkdir -p "${HOME}/.config/fastfetch"
  cp "$FF_CFG" "${HOME}/.config/fastfetch/config.jsonc"
fi

# Logo ShivaOS
LOGO_CFG="$(get_cfg shivaos-logo.jpg)"
if [ -n "$LOGO_CFG" ]; then
  sudo mkdir -p /usr/share/pixmaps
  sudo cp "$LOGO_CFG" /usr/share/pixmaps/shivaos-logo.jpg
  mkdir -p "${HOME}/.local/share/icons"
  cp "$LOGO_CFG" "${HOME}/.local/share/icons/shivaos-logo.jpg"
fi

# Fond d'écran ShivaOS 45 (KDE Plasma 6)
WALL_CFG="$(get_cfg shivaos-wallpaper.jpg)"
if [ -n "$WALL_CFG" ]; then
  sudo mkdir -p /usr/share/wallpapers/ShivaOS/contents/images
  sudo cp "$WALL_CFG" /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg
  if command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
    plasma-apply-wallpaperimage /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg || true
  fi
fi

# Écran KDE "À propos de ce système" -> ShivaOS
ABOUT_CFG="$(get_cfg kcm-about-distrorc)"
if [ -n "$ABOUT_CFG" ]; then
  sudo mkdir -p /etc/xdg
  sudo cp "$ABOUT_CFG" /etc/xdg/kcm-about-distrorc
fi

# Branding sûr et persistant dans /etc/os-release (garde ID=fedora et VERSION_ID intacts pour dnf/RPM Fusion)
sudo tee /usr/local/sbin/shivaos-branding.sh >/dev/null <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[ -f /etc/os-release ] || exit 0
VER="$(grep -E '^VERSION_ID=' /etc/os-release | cut -d= -f2 | tr -d '"')"
[ -n "$VER" ] || VER="$(rpm -E %fedora 2>/dev/null || echo '45')"

if grep -q '^NAME="ShivaOS"$' /etc/os-release && grep -q "^PRETTY_NAME=\"ShivaOS ${VER} (Fedora KDE Gaming)\"$" /etc/os-release; then
  exit 0
fi

sed -i \
  -e 's/^NAME=.*/NAME="ShivaOS"/' \
  -e "s/^PRETTY_NAME=.*/PRETTY_NAME=\"ShivaOS ${VER} (Fedora KDE Gaming)\"/" \
  -e 's|^HOME_URL=.*|HOME_URL="https://shivaos.com/"|' \
  /etc/os-release
EOF
sudo chmod 0755 /usr/local/sbin/shivaos-branding.sh

if [ -f /etc/os-release ] && [ ! -f /etc/os-release.fedora-bak ]; then
  sudo cp /etc/os-release /etc/os-release.fedora-bak || true
fi
sudo /usr/local/sbin/shivaos-branding.sh || true

# Réapplique automatiquement ShivaOS si une mise à jour fedora-release réécrit /etc/os-release
sudo tee /etc/systemd/system/shivaos-branding.service >/dev/null <<'EOF'
[Unit]
Description=Réapplique l'identité ShivaOS dans /etc/os-release

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/shivaos-branding.sh
EOF

sudo tee /etc/systemd/system/shivaos-branding.path >/dev/null <<'EOF'
[Unit]
Description=Surveille /etc/os-release après mise à jour Fedora

[Path]
PathChanged=/etc/os-release
Unit=shivaos-branding.service

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload || true
sudo systemctl enable --now shivaos-branding.path || true

if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
  plasma-apply-colorscheme BreezeDark || true
fi

# TRIM automatique pour SSD
sudo systemctl enable --now fstrim.timer || true

echo ""
echo "============================================"
echo "  Terminé ! Redémarre ton PC pour appliquer"
echo "  tous les pilotes, Snapper et réglages."
echo "============================================"
