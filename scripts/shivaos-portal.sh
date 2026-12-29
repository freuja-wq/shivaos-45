#!/usr/bin/env python3
"""ShivaOS 45 Portal — Interface moderne graphite mat (#0f1012) + orange signal (#ff4f1f)."""

import json
import os
import platform
import subprocess
import sys
import threading
import urllib.request

try:
    import gi
    gi.require_version("Gtk", "3.0")
    gi.require_version("Gdk", "3.0")
    from gi.repository import Gdk, GdkPixbuf, GLib, Gtk
except Exception:
    subprocess.run(
        ["kdialog", "--title", "ShivaOS 45 — Portal", "--msgbox",
         "GTK3 introuvable. Utilise /usr/bin/shivaos-kernel-gui ou Konsole."],
        check=False,
    )
    sys.exit(1)

CSS = b"""
window {
    background-color: #0f1012;
    color: #f3f2ee;
    font-family: "Inter", "Noto Sans", sans-serif;
}
.header {
    background-color: #131518;
    border-bottom: 1px solid #272a30;
    padding: 18px 24px;
}
.brand-title {
    font-size: 20px;
    font-weight: 800;
    letter-spacing: 2px;
    color: #f3f2ee;
}
.brand-sub {
    font-size: 12px;
    color: #939aa4;
}
.ver-pill {
    background-color: #1a1d21;
    border: 1px solid #2f343c;
    border-radius: 999px;
    padding: 4px 12px;
    font-size: 11px;
    font-family: monospace;
    color: #c8cdd4;
}
.card {
    background-color: #15171a;
    border: 1px solid #272a30;
    border-radius: 10px;
    padding: 16px;
}
.card-title {
    font-size: 14px;
    font-weight: 700;
    color: #f3f2ee;
}
.card-desc {
    font-size: 12px;
    color: #939aa4;
}
.btn-primary {
    background-image: none;
    background-color: #ff4f1f;
    color: #ffffff;
    border: 1px solid #ff4f1f;
    border-radius: 6px;
    padding: 7px 14px;
    font-size: 12px;
    font-weight: 700;
}
.btn-primary:hover {
    background-color: #ff673d;
    border-color: #ff673d;
}
.btn-primary:disabled {
    background-color: #2f343c;
    border-color: #2f343c;
    color: #8c939e;
}
.btn-secondary {
    background-image: none;
    background-color: #1e2126;
    color: #e6e8ec;
    border: 1px solid #323740;
    border-radius: 6px;
    padding: 7px 14px;
    font-size: 12px;
    font-weight: 600;
}
.btn-secondary:hover {
    background-color: #272b32;
    border-color: #ff4f1f;
    color: #ffffff;
}
.footer {
    background-color: #121417;
    border-top: 1px solid #272a30;
    padding: 10px 24px;
}
.status-label {
    font-size: 11px;
    font-family: monospace;
    color: #939aa4;
}
.log-view {
    background-color: #0b0d10;
    color: #e6e8ec;
    font-family: "IBM Plex Mono", monospace;
    font-size: 11px;
    padding: 8px;
}
.log-view text {
    background-color: #0b0d10;
    color: #e6e8ec;
}
.link-btn {
    background-image: none;
    background-color: transparent;
    border: none;
    color: #c8cdd4;
    font-size: 12px;
    padding: 4px 8px;
}
.link-btn:hover {
    color: #ff4f1f;
}
"""

GAMING_FLATPAKS = [
    "com.heroicgameslauncher.hgl",
    "com.usebottles.bottles",
    "net.davidotek.pupgui2",
    "org.libretro.RetroArch",
    "dev.vencord.Vesktop",
    "com.obsproject.Studio",
    "org.prismlauncher.PrismLauncher",
]

STREAMING_FLATPAKS = [
    "com.obsproject.Studio",
    "dev.vencord.Vesktop",
    "com.moonlight_stream.Moonlight",
    "io.github.streetpea.Chiaki4deck",
    "com.chatterino.chatterino",
]


class ShivaPortal(Gtk.Window):
    def __init__(self):
        super().__init__(title="ShivaOS 45 — Portal")
        self.set_default_size(940, 560)
        self.set_position(Gtk.WindowPosition.CENTER)
        self.set_resizable(False)

        provider = Gtk.CssProvider()
        provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

        logo_path = "/usr/share/pixmaps/shivaos-logo.jpg"
        if os.path.isfile(logo_path):
            try:
                self.set_icon_from_file(logo_path)
            except Exception:
                pass

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.add(root)

        # Header
        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=14)
        header.get_style_context().add_class("header")
        if os.path.isfile(logo_path):
            try:
                pix = GdkPixbuf.Pixbuf.new_from_file_at_scale(logo_path, 42, 42, True)
                header.pack_start(Gtk.Image.new_from_pixbuf(pix), False, False, 0)
            except Exception:
                pass

        title_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
        t = Gtk.Label(label="SHIVAOS 45", xalign=0)
        t.get_style_context().add_class("brand-title")
        s = Gtk.Label(label="Portal · Gaming, Streaming & Système", xalign=0)
        s.get_style_context().add_class("brand-sub")
        title_box.pack_start(t, False, False, 0)
        title_box.pack_start(s, False, False, 0)
        header.pack_start(title_box, True, True, 0)

        kver = Gtk.Label(label=f"Kernel {platform.release()}")
        kver.set_valign(Gtk.Align.CENTER)
        kver.get_style_context().add_class("ver-pill")
        header.pack_end(kver, False, False, 0)

        acct_btn = Gtk.Button(label=self.get_account_label())
        acct_btn.set_valign(Gtk.Align.CENTER)
        acct_btn.get_style_context().add_class("btn-secondary")
        acct_btn.connect("clicked", self.on_account_dialog)
        header.pack_end(acct_btn, False, False, 0)
        self.acct_btn = acct_btn
        root.pack_start(header, False, False, 0)

        # Grid content
        grid = Gtk.Grid(column_spacing=14, row_spacing=14)
        grid.set_column_homogeneous(True)
        grid.set_margin_top(20)
        grid.set_margin_bottom(20)
        grid.set_margin_start(24)
        grid.set_margin_end(24)

        cards = [
            (
                "Pack Gaming",
                "Heroic, Bottles, ProtonUp-Qt, RetroArch, Vesktop, OBS Studio & Prism Launcher.",
                [("Installer", "primary", self.on_install_gaming)],
            ),
            (
                "Pack Streaming",
                "OBS Studio, Vesktop (Discord Wayland), Moonlight, Chiaki-ng & Chatterino.",
                [("Installer", "primary", self.on_install_streaming)],
            ),
            (
                "Battle.net",
                "Lance l'installeur officiel Blizzard directement dans Lutris.",
                [("Lancer", "primary", self.on_battlenet)],
            ),
            (
                "Kernel Manager",
                "Choisir entre le noyau officiel ShivaOS et CachyOS (BORE).",
                [("Ouvrir", "secondary", self.on_kernel)],
            ),
            (
                "ShivaOS Live",
                "Affiche ton pseudo, jeu détecté automatiquement et lien Twitch sur shivaos.com.",
                [
                    ("Activer", "secondary", self.on_live_start),
                    ("Arrêter", "secondary", self.on_live_stop),
                ],
            ),
            (
                "Navigateurs web",
                "Installe ton navigateur en 1 clic (Firefox, Brave, Chrome, Edge) ou ouvre la Suite Cedelia (Mail, Cloud, Pass...).",
                [
                    ("Firefox", "primary", self.on_install_firefox),
                    ("Brave", "secondary", self.on_install_brave),
                    ("Chrome", "secondary", self.on_install_chrome),
                    ("Edge", "secondary", self.on_install_edge),
                    ("Cedelia", "secondary", self.on_cedelia_suite),
                ],
            ),
            (
                "Mises à jour & Rollback",
                "Mettre à jour ShivaOS 45 de façon atomique ou revenir en arrière en 1 reboot.",
                [
                    ("Mettre à jour", "primary", self.on_upgrade),
                    ("Rollback", "secondary", self.on_rollback),
                ],
            ),
            (
                "Langue & Clavier",
                "Change facilement la langue de l'OS ou la disposition du clavier (FR, BE, CH, US...).",
                [
                    ("Clavier", "secondary", self.on_keyboard_dialog),
                    ("Langue OS", "secondary", self.on_kde_region),
                ],
            ),
            (
                "Annonces & À propos",
                "Dernières nouveautés, versions et infos système ShivaOS 45 (en direct depuis shivaos.com).",
                [
                    ("Annonces", "secondary", self.on_announcements),
                    ("À propos", "secondary", self.on_about),
                ],
            ),
        ]

        for idx, (title, desc, buttons) in enumerate(cards):
            card = self.make_card(title, desc, buttons)
            grid.attach(card, idx % 3, idx // 3, 1, 1)

        root.pack_start(grid, True, True, 0)

        # Footer
        footer = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        footer.get_style_context().add_class("footer")
        self.status = Gtk.Label(label="Prêt.", xalign=0)
        self.status.get_style_context().add_class("status-label")
        footer.pack_start(self.status, True, True, 0)

        self.autostart_flag = os.path.expanduser("~/.config/.shivaos-portal-autostart")
        autostart_cb = Gtk.CheckButton(label="Ouvrir au démarrage")
        autostart_cb.set_active(os.path.isfile(self.autostart_flag))
        autostart_cb.connect("toggled", self.on_toggle_autostart)
        footer.pack_end(autostart_cb, False, False, 6)

        for label, url in [
            ("Forum", "https://shivaos.com/forum/"),
            ("Wiki", "https://shivaos.com/wiki.html"),
            ("Discord", "https://discord.gg/GcjZeYh77C"),
            ("shivaos.com", "https://shivaos.com"),
        ]:
            b = Gtk.Button(label=label)
            b.get_style_context().add_class("link-btn")
            b.connect("clicked", lambda _w, u=url: subprocess.Popen(["xdg-open", u]))
            footer.pack_end(b, False, False, 0)

        root.pack_end(footer, False, False, 0)

    def make_card(self, title, desc, buttons):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        box.get_style_context().add_class("card")

        lbl_t = Gtk.Label(label=title, xalign=0)
        lbl_t.get_style_context().add_class("card-title")
        lbl_d = Gtk.Label(label=desc, xalign=0)
        lbl_d.set_line_wrap(True)
        lbl_d.get_style_context().add_class("card-desc")

        box.pack_start(lbl_t, False, False, 0)
        box.pack_start(lbl_d, True, True, 0)

        btn_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        for text, style, handler in buttons:
            btn = Gtk.Button(label=text)
            btn.get_style_context().add_class("btn-primary" if style == "primary" else "btn-secondary")
            btn.connect("clicked", handler)
            btn_row.pack_start(btn, False, False, 0)
        box.pack_end(btn_row, False, False, 0)
        return box

    def set_status(self, msg):
        GLib.idle_add(self.status.set_text, msg)

    def run_bg(self, label, cmd, ok_msg, err_msg, reboot_prompt=False):
        self.set_status(f"{label}...")
        win = Gtk.Window(title=f"ShivaOS 45 — {label}")
        win.set_transient_for(self)
        win.set_default_size(680, 400)
        win.set_position(Gtk.WindowPosition.CENTER_ON_PARENT)

        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        vbox.set_margin_top(14)
        vbox.set_margin_bottom(14)
        vbox.set_margin_start(16)
        vbox.set_margin_end(16)
        win.add(vbox)

        lbl = Gtk.Label(label=f"{label}...", xalign=0)
        lbl.get_style_context().add_class("card-title")
        vbox.pack_start(lbl, False, False, 0)

        pbar = Gtk.ProgressBar()
        vbox.pack_start(pbar, False, False, 0)

        scrolled = Gtk.ScrolledWindow()
        scrolled.set_policy(Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.AUTOMATIC)
        tv = Gtk.TextView()
        tv.set_editable(False)
        tv.set_cursor_visible(False)
        tv.set_wrap_mode(Gtk.WrapMode.WORD_CHAR)
        tv.get_style_context().add_class("log-view")
        buf = tv.get_buffer()
        scrolled.add(tv)
        vbox.pack_start(scrolled, True, True, 0)

        btn_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        btn_reboot = Gtk.Button(label="Redémarrer maintenant")
        btn_reboot.get_style_context().add_class("btn-primary")
        btn_reboot.set_sensitive(False)
        btn_reboot.connect("clicked", lambda _w: subprocess.Popen(["systemctl", "reboot"]))
        btn_close = Gtk.Button(label="Fermer")
        btn_close.get_style_context().add_class("btn-secondary")
        btn_close.set_sensitive(False)
        btn_close.connect("clicked", lambda _w: win.destroy())
        btn_row.pack_end(btn_close, False, False, 0)
        if reboot_prompt:
            btn_row.pack_end(btn_reboot, False, False, 0)
        vbox.pack_end(btn_row, False, False, 0)

        win.show_all()

        done = {"flag": False}

        def pulse():
            if done["flag"]:
                return False
            pbar.pulse()
            return True

        GLib.timeout_add(120, pulse)

        def append_chunk(text):
            if "\r" in text:
                parts = text.split("\r")
                # Remplace la dernière ligne courante sur retour chariot (\r)
                end_it = buf.get_end_iter()
                line_start = buf.get_iter_at_line(end_it.get_line())
                buf.delete(line_start, end_it)
                buf.insert(buf.get_end_iter(), parts[-1])
            else:
                buf.insert(buf.get_end_iter(), text)
            mark = buf.create_mark(None, buf.get_end_iter(), False)
            tv.scroll_to_mark(mark, 0.0, False, 0.0, 1.0)
            buf.delete_mark(mark)

        def finish(rc):
            done["flag"] = True
            pbar.set_fraction(1.0 if rc == 0 else 0.0)
            msg = ok_msg if rc == 0 else err_msg
            lbl.set_text(msg)
            self.set_status(msg)
            btn_close.set_sensitive(True)
            if reboot_prompt and rc == 0:
                btn_reboot.set_sensitive(True)

        def worker():
            try:
                proc = subprocess.Popen(
                    cmd,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                )
                buf_bytes = b""
                while True:
                    ch = proc.stdout.read(128)
                    if not ch:
                        if buf_bytes:
                            GLib.idle_add(append_chunk, buf_bytes.decode("utf-8", errors="replace"))
                        break
                    buf_bytes += ch
                    if b"\n" in buf_bytes or b"\r" in buf_bytes:
                        txt = buf_bytes.decode("utf-8", errors="replace")
                        buf_bytes = b""
                        GLib.idle_add(append_chunk, txt)
                rc = proc.wait()
            except Exception as exc:
                GLib.idle_add(append_chunk, f"\n[ERREUR] {exc}\n")
                rc = 1
            GLib.idle_add(finish, rc)

        threading.Thread(target=worker, daemon=True).start()

    def ask_reboot(self, msg):
        dlg = Gtk.MessageDialog(
            transient_for=self,
            flags=0,
            message_type=Gtk.MessageType.INFO,
            buttons=Gtk.ButtonsType.YES_NO,
            text=msg,
        )
        dlg.format_secondary_text("Redémarrer maintenant pour appliquer ?")
        resp = dlg.run()
        dlg.destroy()
        if resp == Gtk.ResponseType.YES:
            subprocess.Popen(["systemctl", "reboot"])

    def install_flatpak(self, app_id, label):
        cmd = [
            "bash", "-c",
            f"flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo && "
            f"flatpak install -y flathub {app_id}",
        ]
        self.run_bg(f"Installation de {label}", cmd, f"{label} installé !", f"Erreur lors de l'installation de {label}.")

    def on_install_firefox(self, _w):
        self.install_flatpak("org.mozilla.firefox", "Firefox")

    def on_install_brave(self, _w):
        self.install_flatpak("com.brave.Browser", "Brave")

    def on_install_chrome(self, _w):
        self.install_flatpak("com.google.Chrome", "Chrome")

    def on_install_edge(self, _w):
        self.install_flatpak("com.microsoft.Edge", "Microsoft Edge")

    def on_cedelia_suite(self, _w):
        dlg = Gtk.Dialog(title="Suite Cedelia 1.0 — Sponsor officiel ShivaOS", transient_for=self, flags=0)
        dlg.set_default_size(560, 420)
        box = dlg.get_content_area()
        box.set_spacing(10)
        box.set_margin_top(16)
        box.set_margin_bottom(14)
        box.set_margin_start(18)
        box.set_margin_end(18)

        intro = Gtk.Label(
            label="Écosystème Cedelia (sobre, vert, sans IA imposée) — accès direct :",
            xalign=0,
        )
        intro.get_style_context().add_class("card-title")
        box.pack_start(intro, False, False, 0)

        grid = Gtk.Grid(column_spacing=8, row_spacing=8)
        grid.set_column_homogeneous(True)
        services = [
            ("Search", "https://cedelia.org/"),
            ("Maps", "https://maps.cedelia.org/"),
            ("Mail", "https://mail.cedelia.org/"),
            ("Cloud", "https://cloud.cedelia.org/"),
            ("Pass", "https://pass.cedelia.org/"),
            ("Alias", "https://alias.cedelia.org/"),
            ("Calendar", "https://calendar.cedelia.org/"),
            ("Contacts", "https://contacts.cedelia.org/"),
            ("Authenticator", "https://authenticator.cedelia.org/"),
            ("Mon compte", "https://account.cedelia.org/"),
        ]
        for idx, (label, url) in enumerate(services):
            b = Gtk.Button(label=label)
            b.get_style_context().add_class("btn-primary" if label in ("Search", "Mail", "Cloud") else "btn-secondary")
            b.connect("clicked", lambda _b, u=url: subprocess.Popen(["xdg-open", u]))
            grid.attach(b, idx % 2, idx // 2, 1, 1)
        box.pack_start(grid, False, False, 4)

        mail_info = Gtk.Label(
            label="Cedelia Mail — Configuration Thunderbird / IMAP & SMTP :\n"
                  "• IMAP : mail.cedelia.org:993 (SSL/TLS) — Dovecot Maildir\n"
                  "• SMTP : mail.cedelia.org:587 (STARTTLS)\n"
                  "• Autoconfig Thunderbird : autoconfig.cedelia.org/mail/config-v1.1.xml\n"
                  "• Identifiant : adresse complète + mot de passe d'application (account.cedelia.org)",
            xalign=0,
        )
        mail_info.set_line_wrap(True)
        mail_info.get_style_context().add_class("card-desc")
        box.pack_start(mail_info, False, False, 6)

        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        btn_tb = Gtk.Button(label="Installer Thunderbird (Flatpak)")
        btn_tb.get_style_context().add_class("btn-primary")
        btn_tb.connect("clicked", lambda _b: (dlg.destroy(), self.install_flatpak("org.mozilla.Thunderbird", "Thunderbird")))
        btn_close = Gtk.Button(label="Fermer")
        btn_close.get_style_context().add_class("btn-secondary")
        btn_close.connect("clicked", lambda _b: dlg.destroy())
        row.pack_start(btn_tb, False, False, 0)
        row.pack_end(btn_close, False, False, 0)
        box.pack_end(row, False, False, 0)

        dlg.show_all()
        dlg.run()
        dlg.destroy()

    def on_toggle_autostart(self, widget):
        os.makedirs(os.path.dirname(self.autostart_flag), exist_ok=True)
        if widget.get_active():
            open(self.autostart_flag, "w").close()
            self.set_status("ShivaOS Portal s'ouvrira au démarrage.")
        else:
            if os.path.isfile(self.autostart_flag):
                os.remove(self.autostart_flag)
            self.set_status("Ouverture automatique au démarrage désactivée.")

    def on_toggle_unused_anchor(self):
        pass

    def on_install_gaming(self, _w):
        cmd = [
            "bash", "-c",
            "flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo && "
            "flatpak install -y flathub " + " ".join(GAMING_FLATPAKS),
        ]
        self.run_bg("Installation du pack Gaming", cmd, "Pack Gaming installé !", "Erreur lors de l'installation du pack Gaming.")

    def on_install_streaming(self, _w):
        cmd = [
            "bash", "-c",
            "flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo && "
            "flatpak install -y flathub " + " ".join(STREAMING_FLATPAKS),
        ]
        self.run_bg("Installation du pack Streaming", cmd, "Pack Streaming installé !", "Erreur lors de l'installation du pack Streaming.")

    def on_battlenet(self, _w):
        subprocess.Popen(["lutris", "lutris:install/battlenet"])
        self.set_status("Installeur Battle.net ouvert dans Lutris.")

    def on_kernel(self, _w):
        subprocess.Popen(["/usr/bin/shivaos-kernel-gui"])
        self.set_status("ShivaOS Kernel Manager ouvert.")

    def on_live_start(self, _w):
        subprocess.Popen(["konsole", "-e", "/usr/bin/shivaos-live"])
        self.set_status("ShivaOS Live lancé.")

    def on_live_stop(self, _w):
        self.run_bg("Arrêt de ShivaOS Live", ["/usr/bin/shivaos-live", "--stop"], "ShivaOS Live désactivé.", "Erreur lors de l'arrêt.")

    def on_upgrade(self, _w):
        self.run_bg("Mise à jour ShivaOS 45", ["pkexec", "bootc", "upgrade"], "Mise à jour prête !", "Échec ou aucune mise à jour.", True)

    def on_rollback(self, _w):
        self.run_bg("Rollback en cours", ["pkexec", "bootc", "rollback"], "Rollback prêt !", "Rollback impossible.", True)

    def get_account_label(self):
        cfg_path = os.path.expanduser("~/.config/shivaos-account.json")
        if os.path.isfile(cfg_path):
            try:
                with open(cfg_path, "r", encoding="utf-8") as f:
                    u = json.load(f).get("username", "")
                if u:
                    return f"@{u}"
            except Exception:
                pass
        return "Mon compte"

    def on_account_dialog(self, _w):
        cfg_path = os.path.expanduser("~/.config/shivaos-account.json")
        connected = None
        if os.path.isfile(cfg_path):
            try:
                with open(cfg_path, "r", encoding="utf-8") as f:
                    connected = json.load(f)
            except Exception:
                connected = None

        dlg = Gtk.Dialog(title="Compte ShivaOS 45", transient_for=self, flags=0)
        dlg.set_default_size(420, 260)
        box = dlg.get_content_area()
        box.set_spacing(10)
        box.set_margin_top(16)
        box.set_margin_bottom(14)
        box.set_margin_start(18)
        box.set_margin_end(18)

        if connected and connected.get("token"):
            info = Gtk.Label(
                label=f"Connecté en tant que @{connected.get('username', '?')}\n"
                      f"Ton avatar forum est synchronisé automatiquement\n"
                      f"(écran de login, menu Démarrer & ShivaOS Live).",
                xalign=0,
            )
            box.pack_start(info, False, False, 0)
            row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
            btn_sync = Gtk.Button(label="Synchroniser maintenant")
            btn_sync.get_style_context().add_class("btn-primary")
            btn_web = Gtk.Button(label="Ouvrir mon profil")
            btn_web.get_style_context().add_class("btn-secondary")
            btn_out = Gtk.Button(label="Déconnecter")
            btn_out.get_style_context().add_class("btn-secondary")

            def do_sync(_b):
                subprocess.Popen(["/usr/bin/shivaos-account-sync"])
                self.set_status("Synchronisation de l'avatar lancée.")
                dlg.destroy()

            def do_out(_b):
                try:
                    os.remove(cfg_path)
                except Exception:
                    pass
                self.acct_btn.set_label("Mon compte")
                self.set_status("Compte ShivaOS déconnecté.")
                dlg.destroy()

            btn_sync.connect("clicked", do_sync)
            btn_web.connect("clicked", lambda _b: subprocess.Popen(["xdg-open", "https://shivaos.com/forum/profile.php"]))
            btn_out.connect("clicked", do_out)
            row.pack_start(btn_sync, False, False, 0)
            row.pack_start(btn_web, False, False, 0)
            row.pack_start(btn_out, False, False, 0)
            box.pack_start(row, False, False, 4)
        else:
            lbl = Gtk.Label(
                label="Connecte ton compte shivaos.com/forum pour synchroniser\nton pseudo et ton avatar sur tout l'OS (aucun mot de passe stocké).",
                xalign=0,
            )
            box.pack_start(lbl, False, False, 0)
            e_user = Gtk.Entry()
            e_user.set_placeholder_text("Pseudo ou e-mail")
            e_pass = Gtk.Entry()
            e_pass.set_placeholder_text("Mot de passe")
            e_pass.set_visibility(False)
            box.pack_start(e_user, False, False, 0)
            box.pack_start(e_pass, False, False, 0)
            msg_lbl = Gtk.Label(label="", xalign=0)
            box.pack_start(msg_lbl, False, False, 0)

            row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
            btn_login = Gtk.Button(label="Se connecter")
            btn_login.get_style_context().add_class("btn-primary")
            btn_reg = Gtk.Button(label="Créer un compte")
            btn_reg.get_style_context().add_class("btn-secondary")

            def do_login(_b):
                payload = json.dumps({
                    "username": e_user.get_text().strip(),
                    "password": e_pass.get_text(),
                    "label": "ShivaOS 45 Portal",
                }).encode("utf-8")
                req = urllib.request.Request(
                    "https://shivaos.com/forum/api.php?action=login",
                    data=payload,
                    headers={"Content-Type": "application/json", "User-Agent": "ShivaOS-Portal/45"},
                    method="POST",
                )
                try:
                    with urllib.request.urlopen(req, timeout=10) as resp:
                        res = json.loads(resp.read().decode("utf-8"))
                    if res.get("ok") and res.get("token"):
                        os.makedirs(os.path.dirname(cfg_path), exist_ok=True)
                        with open(cfg_path, "w", encoding="utf-8") as f:
                            json.dump({
                                "token": res["token"],
                                "username": res["user"]["username"],
                                "avatar_hash": "",
                            }, f, indent=2)
                        os.chmod(cfg_path, 0o600)
                        self.acct_btn.set_label(f"@{res['user']['username']}")
                        subprocess.Popen(["/usr/bin/shivaos-account-sync"])
                        self.set_status(f"Connecté (@{res['user']['username']}) — avatar synchronisé !")
                        dlg.destroy()
                    else:
                        msg_lbl.set_text(res.get("error", "Connexion refusée."))
                except Exception:
                    msg_lbl.set_text("Identifiants invalides ou serveur injoignable.")

            btn_login.connect("clicked", do_login)
            btn_reg.connect("clicked", lambda _b: subprocess.Popen(["xdg-open", "https://shivaos.com/forum/auth.php?action=register"]))
            row.pack_start(btn_login, False, False, 0)
            row.pack_start(btn_reg, False, False, 0)
            box.pack_start(row, False, False, 4)

        dlg.show_all()
        dlg.run()
        dlg.destroy()

    def on_kde_region(self, _w):
        dlg = Gtk.Dialog(title="Langue de ShivaOS 45", transient_for=self, flags=0)
        dlg.set_default_size(340, 220)
        box = dlg.get_content_area()
        box.set_spacing(10)
        box.set_margin_top(14)
        box.set_margin_bottom(14)
        box.set_margin_start(16)
        box.set_margin_end(16)

        lbl = Gtk.Label(label="Choisis la langue du système (effet au prochain login) :", xalign=0)
        lbl.set_line_wrap(True)
        box.pack_start(lbl, False, False, 0)

        combo = Gtk.ComboBoxText()
        locales = [
            ("fr_FR.UTF-8", "Français (France)"),
            ("fr_BE.UTF-8", "Français (Belgique)"),
            ("fr_CH.UTF-8", "Français (Suisse)"),
            ("en_US.UTF-8", "English (US)"),
            ("en_GB.UTF-8", "English (UK)"),
            ("de_DE.UTF-8", "Deutsch"),
            ("es_ES.UTF-8", "Español"),
            ("it_IT.UTF-8", "Italiano"),
            ("nl_BE.UTF-8", "Nederlands (België)"),
        ]
        for code, name in locales:
            combo.append(code, name)
        combo.set_active(0)
        box.pack_start(combo, False, False, 0)

        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        btn_apply = Gtk.Button(label="Appliquer")
        btn_apply.get_style_context().add_class("btn-primary")
        btn_adv = Gtk.Button(label="Avancé (KDE)")
        btn_adv.get_style_context().add_class("btn-secondary")

        def apply_lang(_b):
            code = combo.get_active_id() or "fr_FR.UTF-8"
            short = code.split(".")[0]
            subprocess.Popen(["pkexec", "localectl", "set-locale", f"LANG={code}"])
            subprocess.Popen(["kwriteconfig6", "--file", "plasma-localerc", "--group", "Formats", "--key", "LANG", code])
            subprocess.Popen(["kwriteconfig6", "--file", "plasma-localerc", "--group", "Translations", "--key", "LANGUAGE", short])
            self.set_status(f"Langue OS configurée sur {code} (redémarre ta session).")
            dlg.destroy()

        btn_apply.connect("clicked", apply_lang)
        btn_adv.connect("clicked", lambda _b: (subprocess.Popen(["systemsettings", "kcm_regionandlang"]), dlg.destroy()))
        row.pack_start(btn_apply, False, False, 0)
        row.pack_start(btn_adv, False, False, 0)
        box.pack_start(row, False, False, 4)

        dlg.show_all()
        dlg.run()
        dlg.destroy()

    def on_keyboard_dialog(self, _w):
        dlg = Gtk.Dialog(title="Disposition du clavier", transient_for=self, flags=0)
        dlg.set_default_size(340, 220)
        box = dlg.get_content_area()
        box.set_spacing(10)
        box.set_margin_top(14)
        box.set_margin_bottom(14)
        box.set_margin_start(16)
        box.set_margin_end(16)

        lbl = Gtk.Label(label="Choisis la disposition du clavier :", xalign=0)
        box.pack_start(lbl, False, False, 0)

        combo = Gtk.ComboBoxText()
        layouts = [
            ("fr", "Français (AZERTY)"),
            ("be", "Belge (AZERTY)"),
            ("ch", "Suisse (QWERTZ)"),
            ("us", "Américain (QWERTY)"),
            ("gb", "Britannique (QWERTY)"),
            ("de", "Allemand (QWERTZ)"),
            ("es", "Espagnol (QWERTY)"),
        ]
        for code, name in layouts:
            combo.append(code, name)
        combo.set_active(0)
        box.pack_start(combo, False, False, 0)

        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        btn_apply = Gtk.Button(label="Appliquer")
        btn_apply.get_style_context().add_class("btn-primary")
        btn_adv = Gtk.Button(label="Avancé (KDE)")
        btn_adv.get_style_context().add_class("btn-secondary")

        def apply_layout(_b):
            code = combo.get_active_id() or "fr"
            subprocess.Popen(["pkexec", "localectl", "set-x11-keymap", code])
            subprocess.Popen(["kwriteconfig6", "--file", "kxkbrc", "--group", "Layout", "--key", "LayoutList", code])
            subprocess.Popen(["kwriteconfig6", "--file", "kxkbrc", "--group", "Layout", "--key", "Use", "true"])
            subprocess.Popen(["qdbus6", "org.kde.keyboard", "/Layouts", "org.kde.KeyboardLayouts.setLayout", "0"])
            self.set_status(f"Clavier configuré sur {code.upper()}.")
            dlg.destroy()

        btn_apply.connect("clicked", apply_layout)
        btn_adv.connect("clicked", lambda _b: (subprocess.Popen(["systemsettings", "kcm_keyboard"]), dlg.destroy()))
        row.pack_start(btn_apply, False, False, 0)
        row.pack_start(btn_adv, False, False, 0)
        box.pack_start(row, False, False, 4)

        dlg.show_all()
        dlg.run()
        dlg.destroy()

    def on_announcements(self, _w):
        self.set_status("Chargement des annonces ShivaOS...")

        def worker():
            try:
                req_f = urllib.request.Request(
                    "https://shivaos.com/forum/api.php?action=announcements",
                    headers={"User-Agent": "ShivaOS-Portal/45"},
                )
                with urllib.request.urlopen(req_f, timeout=6) as resp:
                    fdata = json.loads(resp.read().decode("utf-8"))
                frows = fdata.get("announcements", [])
                if frows:
                    lines = [f"• {e.get('date', '')} — {e.get('title', '')}\n  {e.get('notes', '')}" for e in frows[:5]]
                    GLib.idle_add(self.show_info, "Annonces Forum ShivaOS 45", "\n\n".join(lines))
                    self.set_status("Prêt.")
                    return
            except Exception:
                pass
            try:
                req = urllib.request.Request(
                    "https://shivaos.com/config.json",
                    headers={"User-Agent": "ShivaOS-Portal/45"},
                )
                with urllib.request.urlopen(req, timeout=8) as resp:
                    data = json.loads(resp.read().decode("utf-8"))
                ver = data.get("version", "45")
                upd = data.get("updatedAt", "—")
                entries = data.get("changelog", [])
                if entries:
                    lines = [f"• {e.get('date', '')} — {e.get('title', '')}\n  {e.get('notes', '')}" for e in entries[:5]]
                    body = "\n\n".join(lines)
                else:
                    body = f"ShivaOS {ver} est à jour ({upd}).\nRejoins Discord pour toutes les annonces en direct."
                title = f"Annonces ShivaOS {ver} ({upd})"
            except Exception:
                title = "Annonces ShivaOS 45"
                body = "Impossible de joindre shivaos.com pour le moment.\nVérifie ta connexion ou consulte Discord."
            GLib.idle_add(self.show_info, title, body)
            self.set_status("Prêt.")

        threading.Thread(target=worker, daemon=True).start()

    def on_about(self, _w):
        body = (
            f"ShivaOS 45 — KDE Plasma 6 Gaming (bootc immuable)\n"
            f"Noyau actif : {platform.release()}\n"
            f"Architecture : {platform.machine()}\n\n"
            f"Images :\n"
            f"• AMD / Intel : quay.io/freuja/shivaos:latest\n"
            f"• NVIDIA : quay.io/freuja/shivaos-nvidia:latest\n\n"
            f"Site : https://shivaos.com\n"
            f"Discord : https://discord.gg/GcjZeYh77C"
        )
        self.show_info("À propos de ShivaOS 45", body)

    def show_info(self, title, body):
        dlg = Gtk.MessageDialog(
            transient_for=self,
            flags=0,
            message_type=Gtk.MessageType.INFO,
            buttons=Gtk.ButtonsType.OK,
            text=title,
        )
        dlg.format_secondary_text(body)
        dlg.run()
        dlg.destroy()


if __name__ == "__main__":
    win = ShivaPortal()
    win.connect("destroy", Gtk.main_quit)
    win.show_all()
    Gtk.main()
