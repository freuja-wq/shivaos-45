# ShivaOS 45 (AMD/Intel) — Image immuable bootc basée sur Bazzite (Fedora 45 KDE Plasma 6)
# Inclut déjà : KDE Plasma 6 complet, SDDM, Konsole, Dolphin, Steam, Lutris, Gamescope,
# GameMode, MangoHud, Wine, manettes (xpadneo/xone/DualSense), Vulkan/Mesa & codecs.

FROM ghcr.io/ublue-os/bazzite:stable

ARG FEDORA_VER=45
ARG EDITION="KDE Gaming"

# 1. Dépendance GTK3 pour ShivaOS Portal (vérifiée au build) + commandes ShivaOS
RUN dnf install -y python3-gobject gtk3 \
    && python3 -c 'import gi; gi.require_version("Gtk","3.0"); gi.require_version("Gdk","3.0"); from gi.repository import Gdk,GdkPixbuf,GLib,Gtk; print("GTK3+GDK3 OK")' \
    && dnf clean all
COPY scripts/shivaos-portal.sh /usr/bin/shivaos-portal
COPY scripts/shivaos-live.sh /usr/bin/shivaos-live
COPY scripts/shivaos-kernel-gui.sh /usr/bin/shivaos-kernel-gui
COPY scripts/shivaos-account-sync.sh /usr/bin/shivaos-account-sync
RUN chmod 0755 /usr/bin/shivaos-portal /usr/bin/shivaos-live /usr/bin/shivaos-kernel-gui /usr/bin/shivaos-account-sync

# Synchro automatique de l'avatar / compte ShivaOS (au login + toutes les 15 min)
RUN mkdir -p /usr/lib/systemd/user/timers.target.wants \
    && printf '[Unit]\nDescription=Synchro compte et avatar ShivaOS 45\n\n[Service]\nType=oneshot\nExecStart=/usr/bin/shivaos-account-sync\n' > /usr/lib/systemd/user/shivaos-account-sync.service \
    && printf '[Unit]\nDescription=Timer synchro compte et avatar ShivaOS 45\n\n[Timer]\nOnStartupSec=30s\nOnUnitActiveSec=15min\n\n[Install]\nWantedBy=timers.target\n' > /usr/lib/systemd/user/shivaos-account-sync.timer \
    && ln -sf ../shivaos-account-sync.timer /usr/lib/systemd/user/timers.target.wants/shivaos-account-sync.timer

# 2. Optimisations système & configs ShivaOS 45
COPY configs/99-gaming.conf /usr/lib/sysctl.d/99-shivaos-gaming.conf
COPY configs/kcm-about-distrorc /etc/xdg/kcm-about-distrorc
COPY configs/shivaos-logo.jpg /usr/share/pixmaps/shivaos-logo.jpg
COPY configs/shivaos-plymouth.png /usr/share/pixmaps/shivaos-plymouth.png
COPY configs/shivaos-wallpaper.jpg /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg
COPY website/cedelia-logo.png /usr/share/pixmaps/cedelia-logo.png

# --- Cedelia Browser STABLE (navigateur par défaut ShivaOS 45.2, suit la dernière version stable signée) ---
RUN curl -fsSL https://updates.cedelia.org/rpm/cedelia-browser.repo \
      -o /etc/yum.repos.d/cedelia-browser.repo \
    && rpm --import https://updates.cedelia.org/keys/RPM-GPG-KEY-cedelia-browser.asc \
    && dnf5 -y install --enablerepo=cedelia-browser-stable --refresh cedelia-browser \
    && echo "CEDELIA_RPM_VERIFIED=$(rpm -q cedelia-browser)" \
    && stat -c 'CHROME_SANDBOX=%a %U:%G %n' /usr/lib64/cedelia-browser/chrome-sandbox \
    && dnf5 clean all

# Lanceurs natifs Suite Cedelia 1.0 (OPTIONNELS par application via ShivaOS Portal — desactives par defaut)
RUN mkdir -p /usr/share/icons/hicolor/scalable/apps /usr/share/shivaos/cedelia-apps \
    && curl -fsSL https://account.cedelia.org/portal/static/logo.svg \
         -o /usr/share/icons/hicolor/scalable/apps/cedelia-suite.svg || true \
    && printf '%s\n' \
      'cedelia-mail|Cedelia Mail|https://mail.cedelia.org/|CedeliaSuite;' \
      'cedelia-cloud|Cedelia Cloud|https://cloud.cedelia.org/|CedeliaSuite;' \
      'cedelia-pass|Cedelia Pass|https://pass.cedelia.org/|CedeliaSuite;' \
      'cedelia-alias|Cedelia Alias|https://alias.cedelia.org/|CedeliaSuite;' \
      'cedelia-authenticator|Cedelia Authenticator|https://authenticator.cedelia.org/|CedeliaSuite;' \
      'cedelia-calendar|Cedelia Calendar|https://calendar.cedelia.org/|CedeliaSuite;' \
      'cedelia-contacts|Cedelia Contacts|https://contacts.cedelia.org/|CedeliaSuite;' \
      'cedelia-maps|Cedelia Maps|https://maps.cedelia.org/|CedeliaSuite;' \
      | while IFS='|' read -r id name url cats; do \
          printf '[Desktop Entry]\nName=%s\nExec=cedelia-browser --app=%s --ozone-platform-hint=auto\nIcon=cedelia-suite\nType=Application\nTerminal=false\nCategories=%s\nStartupWMClass=%s\n' \
            "$name" "$url" "$cats" "$id" > "/usr/share/shivaos/cedelia-apps/${id}.desktop"; \
        done \
    && mkdir -p /usr/share/desktop-directories /etc/xdg/menus/applications-merged \
    && printf '[Desktop Entry]\nType=Directory\nName=Suite Cedelia\nComment=Applications natives Cedelia\nIcon=cedelia-suite\n' \
         > /usr/share/desktop-directories/cedelia-suite.directory \
    && printf '<!DOCTYPE Menu PUBLIC "-//freedesktop//DTD Menu 1.0//EN" "http://www.freedesktop.org/standards/menu-spec/menu-1.0.dtd">\n<Menu>\n  <Name>Applications</Name>\n  <Menu>\n    <Name>Suite Cedelia</Name>\n    <Directory>cedelia-suite.directory</Directory>\n    <Include>\n      <Category>CedeliaSuite</Category>\n    </Include>\n  </Menu>\n</Menu>\n' \
         > /etc/xdg/menus/applications-merged/cedelia-suite.menu \
    && gtk-update-icon-cache -f -t /usr/share/icons/hicolor 2>/dev/null || true

# Cedelia Bridge v0.2 — WebDAV local (127.0.0.1:4242) + AES-256-GCM en RAM (active uniquement si Cloud est active dans Portal)
COPY scripts/shivaos-monitor /usr/bin/shivaos-monitor
COPY configs/shivaos-monitor.desktop /usr/share/applications/shivaos-monitor.desktop
COPY scripts/shivaos-gamepad /usr/bin/shivaos-gamepad
COPY configs/shivaos-gamepad.desktop /usr/share/applications/shivaos-gamepad.desktop
COPY scripts/cedelia-bridge.py /usr/bin/cedelia-bridge
COPY configs/cedelia-bridge.service /usr/lib/systemd/user/cedelia-bridge.service
COPY configs/cedelia-cloud-dolphin.desktop /usr/share/shivaos/cedelia-apps/cedelia-cloud-dolphin.desktop
RUN dnf5 -y install libsecret python3-cryptography \
    && dnf5 clean all \
    && chmod 0755 /usr/bin/cedelia-bridge /usr/bin/shivaos-monitor /usr/bin/shivaos-gamepad \
    && chmod 0644 /usr/lib/systemd/user/cedelia-bridge.service /usr/share/shivaos/cedelia-apps/cedelia-cloud-dolphin.desktop /usr/share/applications/shivaos-monitor.desktop /usr/share/applications/shivaos-gamepad.desktop

# Navigateur par défaut système (XDG / KDE Plasma 6)
RUN mkdir -p /etc/xdg \
    && printf '%s\n' \
      '[Default Applications]' \
      'text/html=cedelia-browser.desktop' \
      'application/xhtml+xml=cedelia-browser.desktop' \
      'application/pdf=cedelia-browser.desktop' \
      'x-scheme-handler/http=cedelia-browser.desktop' \
      'x-scheme-handler/https=cedelia-browser.desktop' \
      > /etc/xdg/mimeapps.list \
    && printf '%s\n' \
      '[General]' \
      'BrowserApplication=cedelia-browser.desktop' \
      > /etc/xdg/kdeglobals

# Page d'accueil, nouvel onglet & moteur de recherche par défaut : Cedelia Search (modifiables par l'utilisateur)
RUN mkdir -p /etc/chromium/policies/recommended \
    && printf '%s\n' \
      '{' \
      '  "HomepageLocation": "https://cedelia.org/",' \
      '  "HomepageIsNewTabPage": false,' \
      '  "NewTabPageLocation": "https://cedelia.org/",' \
      '  "RestoreOnStartup": 4,' \
      '  "RestoreOnStartupURLs": ["https://cedelia.org/"],' \
      '  "DefaultSearchProviderEnabled": true,' \
      '  "DefaultSearchProviderName": "Cedelia Search",' \
      '  "DefaultSearchProviderSearchURL": "https://cedelia.org/?q={searchTerms}",' \
      '  "DefaultSearchProviderSuggestURL": "https://cedelia.org/v1/search/suggest?q={searchTerms}"' \
      '}' \
      > /etc/chromium/policies/recommended/cedelia-search.json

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

COPY configs/shivaos-discord.svg /usr/share/icons/hicolor/scalable/apps/shivaos-discord.svg
RUN cat > /usr/share/applications/shivaos-discord.desktop <<'EOF'
[Desktop Entry]
Name=ShivaOS Discord
Comment=Rejoindre la communauté Discord ShivaOS
Exec=xdg-open https://discord.gg/GcjZeYh77C
Icon=shivaos-discord
Terminal=false
Type=Application
Categories=Network;
EOF

RUN cat > /usr/share/applications/shivaos-kernel.desktop <<'EOF'
[Desktop Entry]
Name=ShivaOS Kernel Manager
Comment=Choisir entre le noyau officiel ShivaOS et CachyOS (BORE)
Exec=/usr/bin/shivaos-kernel-gui
Icon=shivaos-portal
Terminal=false
Type=Application
Categories=System;Settings;
EOF

RUN cat > /usr/share/applications/shivaos-portal.desktop <<'EOF'
[Desktop Entry]
Name=ShivaOS Portal
Comment=Installer les apps gaming, Battle.net, kernel custom et mises à jour ShivaOS 45
Exec=/usr/bin/shivaos-portal
Icon=shivaos-portal
Terminal=false
Type=Application
Categories=System;Game;
EOF
RUN mkdir -p /usr/share/icons/hicolor/160x160/apps /usr/share/icons/hicolor/256x256/apps \
    && cp /usr/share/pixmaps/shivaos-plymouth.png /usr/share/icons/hicolor/160x160/apps/shivaos-portal.png \
    && cp /usr/share/pixmaps/shivaos-plymouth.png /usr/share/icons/hicolor/256x256/apps/shivaos-portal.png

# Remplace TOUTES les références à Bazzite Portal (yafti_gtk) dans les pins Plasma par ShivaOS Portal
RUN grep -rl 'yafti_gtk' /usr/share/plasma /etc 2>/dev/null \
      | xargs -r sed -i 's/io\.github\.ublue_os\.yafti_gtk\.desktop/shivaos-portal.desktop/g' || true
# Épingle aussi Cedelia Browser à la place de preferred://browser
RUN grep -rl 'preferred://browser' /usr/share/plasma/shells 2>/dev/null \
      | xargs -r sed -i 's|preferred://browser|applications:cedelia-browser.desktop|g' || true

# Supprimer complètement Bazzite Portal (yafti_gtk), bazzite-updater, docs & leur autostart
RUN rm -rf /usr/share/applications/*bazzite-portal*.desktop \
           /usr/share/applications/*bazzite-updater*.desktop \
           /usr/share/applications/*bazzite-documentation*.desktop \
           /usr/share/applications/*discourse*.desktop \
           /usr/share/applications/*yafti*.desktop \
           /etc/xdg/autostart/*announcement*.desktop \
           /etc/xdg/autostart/*bazzite*.desktop \
           /etc/xdg/autostart/*yafti*.desktop \
           /etc/xdg/autostart/*fcitx*.desktop \
           /etc/skel/.config/autostart/*bazzite* \
           /etc/skel/.config/autostart/*yafti* \
           /usr/lib/systemd/user/*yafti* \
           /usr/lib/systemd/user/*bazzite-portal* \
           /usr/lib/systemd/user/default.target.wants/*yafti* \
           /usr/lib/systemd/user/graphical-session.target.wants/*yafti* \
           /usr/share/yafti \
           /usr/bin/yafti* \
           /usr/bin/bazzite-portal* \
           /usr/bin/bazzite-updater* 2>/dev/null || true

RUN cp /usr/share/applications/shivaos-discord.desktop /etc/skel/Desktop/ShivaOS-Discord.desktop \
    && cp /usr/share/applications/shivaos-portal.desktop /etc/skel/Desktop/ShivaOS-Portal.desktop \
    && chmod +x /etc/skel/Desktop/ShivaOS-Discord.desktop /etc/skel/Desktop/ShivaOS-Portal.desktop

# 4. Boot graphique garanti (plasmalogin / Fedora 45 KDE Plasma 6)
RUN systemctl set-default graphical.target || true
RUN systemctl enable plasmalogin.service || systemctl enable sddm.service || true

# 4b. Nettoyage visuel complet Bazzite (annonces, fond d'écran, login, icônes Start/logo PNG+SVG+SVGZ, splash KDE)
RUN rm -f /etc/xdg/autostart/*announcement*.desktop /etc/xdg/autostart/*bazzite*.desktop /etc/xdg/autostart/*fcitx*.desktop 2>/dev/null || true
RUN python3 -c 'import base64, gzip; \
    b64 = base64.b64encode(open("/usr/share/pixmaps/shivaos-plymouth.png", "rb").read()).decode("ascii"); \
    svg = f"<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 160 160\" width=\"160\" height=\"160\"><image href=\"data:image/png;base64,{b64}\" width=\"160\" height=\"160\"/></svg>"; \
    open("/usr/share/pixmaps/shivaos-logo.svg", "w").write(svg); \
    open("/usr/share/pixmaps/shivaos-logo.svgz", "wb").write(gzip.compress(svg.encode("utf-8")))'
RUN find /usr/share/wallpapers /usr/share/sddm /usr/share/plasmalogin \( -iname "*bazzite*" -o -iname "*convergence*" \) -type f \( -name "*.png" -o -name "*.jpg" -o -name "*.jpeg" -o -name "*.jxl" -o -name "*.webp" \) \
      -exec sh -c 'cp /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg "$1"' _ {} \; 2>/dev/null || true
RUN find /usr/share/icons /usr/share/plasma /usr/share/pixmaps \( -iname "*bazzite*" -o -iname "start-here*" -o -iname "distributor-logo*" \) -type f -name "*.png" \
      -exec sh -c 'cp /usr/share/pixmaps/shivaos-plymouth.png "$1"' _ {} \; 2>/dev/null || true
RUN find /usr/share/icons /usr/share/plasma /usr/share/pixmaps \( -iname "*bazzite*" -o -iname "start-here*" -o -iname "distributor-logo*" \) -type f -name "*.svg" \
      -exec sh -c 'cp /usr/share/pixmaps/shivaos-logo.svg "$1"' _ {} \; 2>/dev/null || true
RUN find /usr/share/icons /usr/share/plasma /usr/share/pixmaps \( -iname "*bazzite*" -o -iname "start-here*" -o -iname "distributor-logo*" \) -type f -name "*.svgz" \
      -exec sh -c 'cp /usr/share/pixmaps/shivaos-logo.svgz "$1"' _ {} \; 2>/dev/null || true
RUN command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -f -t /usr/share/icons/hicolor 2>/dev/null || true

# Remplace le fond de login/lockscreen & des scripts Plasma (convergence.jxl -> ShivaOS 45)
RUN printf '[Greeter][Wallpaper][org.kde.image][General]\nImage=/usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg\nPreviewImage=/usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg\n' > /etc/xdg/kscreenlockerrc \
    && find /usr/share/plasma/look-and-feel -name "*.js" -type f -exec sed -i 's|/usr/share/wallpapers/convergence\.jxl|/usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg|g' {} + 2>/dev/null || true

# Remplace le splash KDE (après login) par un écran ShivaOS 45 (logo S + fond graphite #0f1012)
RUN mkdir -p /usr/share/plasma/look-and-feel/org.shivaos.desktop/contents/splash/images \
    && cp /usr/share/pixmaps/shivaos-plymouth.png /usr/share/plasma/look-and-feel/org.shivaos.desktop/contents/splash/images/logo.png \
    && cat > /usr/share/plasma/look-and-feel/org.shivaos.desktop/metadata.json <<'EOF'
{
    "KPackageStructure": "Plasma/LookAndFeel",
    "KPlugin": {
        "Id": "org.shivaos.desktop",
        "Name": "ShivaOS 45",
        "Description": "ShivaOS 45 Splash"
    }
}
EOF
RUN cat > /usr/share/plasma/look-and-feel/org.shivaos.desktop/contents/splash/Splash.qml <<'EOF'
import QtQuick
Rectangle {
    id: root
    color: "#0f1012"
    Image {
        anchors.centerIn: parent
        source: "images/logo.png"
        width: 140
        height: 140
        fillMode: Image.PreserveAspectFit
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 105
        width: 180
        height: 3
        radius: 2
        color: "#272a30"
        Rectangle {
            height: 3
            radius: 2
            color: "#ff4f1f"
            width: parent.width * (stage / 6.0)
            Behavior on width { NumberAnimation { duration: 250 } }
        }
    }
    property int stage: 1
}
EOF
RUN for d in /usr/share/plasma/look-and-feel/com.valve.vapor.desktop /usr/share/plasma/look-and-feel/com.valve.vgui.desktop; do \
      if [ -d "$d/contents/splash" ]; then \
        mkdir -p "$d/contents/splash/images"; \
        cp /usr/share/plasma/look-and-feel/org.shivaos.desktop/contents/splash/Splash.qml "$d/contents/splash/Splash.qml"; \
        cp /usr/share/pixmaps/shivaos-plymouth.png "$d/contents/splash/images/logo.png"; \
        cp /usr/share/pixmaps/shivaos-logo.svgz "$d/contents/splash/images/bazzite_logo.svgz"; \
      fi; \
    done
RUN printf '[KSplash]\nEngine=KSplashQML\nTheme=org.shivaos.desktop\n' > /etc/xdg/ksplashrc

# Pré-charge les 9 dispositions clavier dans kxkbrc pour bascule INSTANTANÉE en direct dans le Wizard Plasma 6 Wayland
RUN mkdir -p /etc/skel/.config \
    && printf '[Layout]\nLayoutList=fr,be,ch,us,gb,de,es,it,nl\nVariantList=,,,,,,,,\nDisplayNames=,,,,,,,,\nUse=true\nResetOldOptions=true\nSwitchMode=Global\n' \
       > /etc/skel/.config/kxkbrc

# Auto-application au 1er login (pour NOUVEAUX ET EXISTANTS utilisateurs via /etc/xdg/autostart)
RUN mkdir -p /etc/xdg/autostart
RUN cat > /usr/bin/shivaos-firstboot-kde <<'EOF'
#!/usr/bin/env bash
STAMP="${HOME}/.config/.shivaos-45-branded-v11"
# Nettoie toujours l'ancien pin Bazzite Portal (yafti_gtk) dans la barre des tâches Plasma des utilisateurs existants
APPLETS_RC="${HOME}/.config/plasma-org.kde.plasma.desktop-appletsrc"
if [ -f "$APPLETS_RC" ] && grep -q 'yafti_gtk' "$APPLETS_RC"; then
  sed -i 's/io\.github\.ublue_os\.yafti_gtk\.desktop/shivaos-portal.desktop/g' "$APPLETS_RC" || true
  if command -v qdbus6 >/dev/null 2>&1; then
    for _i in 1 2 3 4 5; do
      qdbus6 org.kde.plasmashell /PlasmaShell >/dev/null 2>&1 && break
      sleep 1
    done
    qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
      const fixList = (v) => {
        const arr = Array.isArray(v) ? v : (typeof v === "string" ? v.split(",") : []);
        return arr.filter(Boolean).map(x => x.replace(/io\.github\.ublue_os\.yafti_gtk\.desktop/g, "shivaos-portal.desktop"));
      };
      panels().forEach(p => p.widgets().forEach(w => {
        if (w.type === "org.kde.plasma.kickoff") {
          w.currentConfigGroup = ["General"];
          w.writeConfig("icon", "/usr/share/pixmaps/shivaos-plymouth.png");
          w.writeConfig("favorites", fixList(w.readConfig("favorites", "")));
          w.reloadConfig();
        }
        if (w.type === "org.kde.plasma.icontasks") {
          w.currentConfigGroup = ["General"];
          w.writeConfig("launchers", fixList(w.readConfig("launchers", "")));
          w.reloadConfig();
        }
      }));
    ' >/dev/null 2>&1 || true
  fi
fi
# Ouvre ShivaOS Portal au 1er démarrage (et ensuite si la case "Ouvrir au démarrage" est cochée)
PORTAL_STAMP="${HOME}/.config/.shivaos-portal-shown"
PORTAL_AUTO="${HOME}/.config/.shivaos-portal-autostart"
if [ -x /usr/bin/shivaos-portal ]; then
  if [ ! -f "$PORTAL_STAMP" ]; then
    touch "$PORTAL_STAMP"
    nohup /usr/bin/shivaos-portal >/dev/null 2>&1 &
  elif [ -f "$PORTAL_AUTO" ]; then
    nohup /usr/bin/shivaos-portal >/dev/null 2>&1 &
  fi
fi
[ -f "$STAMP" ] && exit 0
if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
  plasma-apply-colorscheme BreezeDark || true
fi
if command -v plasma-apply-wallpaperimage >/dev/null 2>&1 && [ -f /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg ]; then
  plasma-apply-wallpaperimage /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg || true
fi
# Met à jour le raccourci Discord et ajoute ShivaOS Portal sur le bureau
DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || echo "${HOME}/Desktop")"
if [ -d "$DESKTOP_DIR" ]; then
  [ -f /usr/share/applications/shivaos-discord.desktop ] && cp /usr/share/applications/shivaos-discord.desktop "${DESKTOP_DIR}/ShivaOS-Discord.desktop" && chmod +x "${DESKTOP_DIR}/ShivaOS-Discord.desktop" || true
  [ -f /usr/share/applications/shivaos-portal.desktop ] && cp /usr/share/applications/shivaos-portal.desktop "${DESKTOP_DIR}/ShivaOS-Portal.desktop" && chmod +x "${DESKTOP_DIR}/ShivaOS-Portal.desktop" || true
fi
# Remplace aussi l'icône du bouton Menu Démarrer (Kickoff) par le logo S ShivaOS et remplace les pins Bazzite Portal
if command -v qdbus6 >/dev/null 2>&1; then
  for _i in $(seq 1 15); do
    qdbus6 org.kde.plasmashell /PlasmaShell >/dev/null 2>&1 && break
    sleep 1
  done
  qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
    const fixList = (v) => {
      const arr = Array.isArray(v) ? v : (typeof v === "string" ? v.split(",") : []);
      return arr.filter(Boolean).map(x => x.replace(/io\.github\.ublue_os\.yafti_gtk\.desktop/g, "shivaos-portal.desktop"));
    };
    panels().forEach(p => p.widgets().forEach(w => {
      if (w.type === "org.kde.plasma.kickoff") {
        w.currentConfigGroup = ["General"];
        w.writeConfig("icon", "/usr/share/pixmaps/shivaos-plymouth.png");
        w.writeConfig("favorites", fixList(w.readConfig("favorites", "")));
        w.reloadConfig();
      }
      if (w.type === "org.kde.plasma.icontasks") {
        w.currentConfigGroup = ["General"];
        w.writeConfig("launchers", fixList(w.readConfig("launchers", "")));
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

# Thème ShivaOS 45 pour l'installateur graphique Anaconda (graphite #0f1012 + orange #ff4f1f)
RUN if [ -d /usr/share/anaconda ]; then \
      find /usr/share/anaconda/pixmaps -type f \( -iname "*sidebar*" -o -iname "*topbar*" -o -iname "*header*" -o -iname "*banner*" \) \( -name "*.png" -o -name "*.jpg" \) \
        -exec cp /usr/share/wallpapers/ShivaOS/contents/images/1920x1080.jpg {} \; 2>/dev/null || true; \
      find /usr/share/anaconda/pixmaps -type f -iname "*logo*" -name "*.png" \
        -exec cp /usr/share/pixmaps/shivaos-plymouth.png {} \; 2>/dev/null || true; \
      printf 'window, .anaconda-main-window, .spoke-box { background-color: #0f1012; color: #f3f2ee; }\nbutton.suggested-action, .anaconda-hub-button { background-image: none; background-color: #ff4f1f; color: #ffffff; border-color: #ff4f1f; }\n' > /usr/share/anaconda/shivaos-anaconda.css; \
      if [ -f /usr/share/anaconda/anaconda-gtk.css ]; then \
        cat /usr/share/anaconda/shivaos-anaconda.css >> /usr/share/anaconda/anaconda-gtk.css; \
      fi; \
    fi

# 5. Suppression du branding terminal Bazzite & identité complète ShivaOS 45
RUN rm -f /etc/profile.d/user-motd.sh /etc/profile.d/bazzite-neofetch.sh /etc/motd.d/boot-status || true
COPY scripts/shivaos-motd.sh /etc/profile.d/shivaos-motd.sh
RUN chmod 0644 /etc/profile.d/shivaos-motd.sh && : > /etc/motd

# Renomme les entrées GRUB BLS ("Bazzite" -> "ShivaOS 45")
RUN cat > /etc/systemd/system/shivaos-grub-brand.service <<'EOF'
[Unit]
Description=Renomme les entrees GRUB en ShivaOS 45
ConditionPathExists=/boot/loader/entries
After=local-fs.target
Before=multi-user.target

[Service]
Type=oneshot
ExecStart=/bin/sh -c "mount -o remount,rw /boot && sed -i -E 's/^title[[:space:]]+Bazzite/title ShivaOS 45/I' /boot/loader/entries/*.conf && mount -o remount,ro /boot"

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
      /usr/lib/os-release \
    && ln -sf ../usr/lib/os-release /etc/os-release

# 6. Nettoyage
RUN rm -rf /tmp/* /var/cache/* && ostree container commit || true
