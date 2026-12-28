# ShivaOS (Fedora Classique / Mutable)

Configuration gaming prête à l'emploi pour une installation fraîche de **Fedora 45 KDE Plasma Desktop**, avec **noyau officiel Fedora**, détection automatique **AMD / Intel / NVIDIA**, support complet des **manettes**, raccourci **Discord ShivaOS** sur le bureau, et outils pour gérer tes **mises à jour** et **montées de version majeures** toi-même.

Site officiel : https://shivaos.com

## Contenu du dépôt

- `setup-gaming.sh` : installation complète (RPM Fusion, Flathub, pilotes GPU auto, Steam, Lutris, Heroic, Bottles, manettes, codecs, optimisations gaming).
- `update.sh` : mise à jour régulière (dépôt Git si présent, `dnf`, `flatpak`, configs).
- `upgrade-fedora.sh` : assistant de montée de version majeure Fedora (ex. `44` → `45`).
- `configs/99-gaming.conf` : optimisations noyau réseau & mémoire (`vm.max_map_count`, TCP `bbr`).
- `configs/MangoHud.conf` : profil MangoHud lisible par défaut.
- `configs/fastfetch.jsonc` : identité système légère **ShivaOS**.

## Installation rapide (sur Fedora KDE fraîche)

Depuis le dépôt Git :

```bash
git clone https://github.com/<TON_USER>/shivaos-fedora.git
cd shivaos-fedora
chmod +x setup-gaming.sh update.sh upgrade-fedora.sh
./setup-gaming.sh
```

*(Tu pourras aussi mettre une commande directe sur https://shivaos.com une fois le dépôt publié.)*

Redémarre ensuite le PC.

## Identité visuelle

ShivaOS conserve **Breeze Dark** (KDE Plasma officiel) pour éviter toute casse lors des mises à jour majeures, accompagné d'une config `fastfetch` ShivaOS. Tu peux simplement ajouter ton fond d'écran ShivaOS si tu le souhaites.

## Launchers, émulation & communauté inclus

- **Steam** (RPM Fusion) : jeux Steam + Proton.
- **Lutris** : idéal pour **Battle.net**, EA App, Ubisoft Connect, etc. (+ raccourci **Installer Battle.net (Lutris)** en 1 clic).
- **Heroic Games Launcher** (Flatpak) : Epic Games, GOG, Amazon Games.
- **Bottles** (Flatpak) : préfixes Windows isolés.
- **ProtonUp-Qt** (Flatpak) : gestion de **GE-Proton**.
- **RetroArch** (Flatpak) : émulation.
- **Vesktop** (Flatpak) : client Discord avec partage d'écran/audio fluide sur Wayland.
- **OBS Studio** (Flatpak) : enregistrement & streaming.
- **Prism Launcher** (Flatpak) : Minecraft.

## Manettes & périphériques

- **Base** : `steam-devices`, `bluez`, `SDL2`, `hidapi`, `evtest` (DualSense, DualShock 4, Switch Pro, Xbox, 8BitDo…).
- **Xbox Bluetooth** : `xpadneo` (COPR `atim/xpadneo`).
- **Xbox dongle USB sans fil** : `xone` + `lpf-xone-firmware` (COPR `jackgreiner/xone-git`).
- **DualSense** : `dualsensectl` (COPR `trixieua/dualsensectl`).
- **RGB / souris / Logitech** : `OpenRGB`, `Piper`, `Solaar`.

## Sécurité / Rollback Btrfs

- **Snapper** + `python3-dnf-plugin-snapper` : snapshots Btrfs automatiques avant/après `dnf`.
- **grub-btrfs** (COPR `kylegospo/grub-btrfs`) : ajoute les snapshots dans le menu GRUB pour redémarrer dessus en cas de souci.

## Mises à jour régulières

```bash
./update.sh
```

## Montée de version majeure Fedora

```bash
./upgrade-fedora.sh 45
```

*(Remplace `45` par la version Fedora cible.)*
Si `snapper` est installé, le script tente de créer un snapshot Btrfs de sécurité avant le téléchargement.
