#!/usr/bin/env python3
"""ShivaOS 45 — Synchronisation automatique du compte & avatar (forum -> OS KDE)."""

import json
import os
import subprocess
import sys
import urllib.request

CONFIG_PATH = os.path.expanduser("~/.config/shivaos-account.json")
FACE_PATH = os.path.expanduser("~/.face")
FACE_ICON_PATH = os.path.expanduser("~/.face.icon")
API_ME = "https://shivaos.com/forum/api.php?action=me"
UA = "ShivaOS-Portal/45"


def load_cfg():
    if not os.path.isfile(CONFIG_PATH):
        return None
    try:
        with open(CONFIG_PATH, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return None


def save_cfg(cfg):
    os.makedirs(os.path.dirname(CONFIG_PATH), exist_ok=True)
    with open(CONFIG_PATH, "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)
    try:
        os.chmod(CONFIG_PATH, 0o600)
    except Exception:
        pass


def fetch_me(token):
    req = urllib.request.Request(
        API_ME,
        headers={"Authorization": f"Bearer {token}", "User-Agent": UA},
    )
    with urllib.request.urlopen(req, timeout=10) as resp:
        return json.loads(resp.read().decode("utf-8"))


def download_avatar(url, dest):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=12) as resp:
        data = resp.read()
    if len(data) < 64 or len(data) > 4 * 1024 * 1024:
        return False
    tmp = dest + ".tmp"
    with open(tmp, "wb") as f:
        f.write(data)
    os.replace(tmp, dest)
    return True


def apply_kde_avatar(path):
    try:
        with open(path, "rb") as src, open(FACE_ICON_PATH, "wb") as dst:
            dst.write(src.read())
    except Exception:
        pass
    try:
        uid = os.getuid()
        subprocess.run(
            [
                "dbus-send", "--system", "--dest=org.freedesktop.Accounts",
                "--type=method_call", f"/org/freedesktop/Accounts/User{uid}",
                "org.freedesktop.Accounts.User.SetIconFile", f"string:{path}",
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
    except Exception:
        pass


def sync_now(quiet=True):
    cfg = load_cfg()
    if not cfg or not cfg.get("token"):
        return 0
    try:
        res = fetch_me(cfg["token"])
    except Exception as exc:
        if not quiet:
            print(f"[shivaos-account-sync] erreur API: {exc}", file=sys.stderr)
        return 1
    if not res.get("ok") or "user" not in res:
        return 1
    user = res["user"]
    cfg["username"] = user.get("username", cfg.get("username", ""))
    cfg["role"] = user.get("role", "member")
    cfg["twitch"] = user.get("twitch", "")
    new_hash = user.get("avatar_hash", "")
    avatar_url = user.get("avatar_url", "")
    if avatar_url and (new_hash != cfg.get("avatar_hash", "") or not os.path.isfile(FACE_PATH)):
        try:
            if download_avatar(avatar_url, FACE_PATH):
                apply_kde_avatar(FACE_PATH)
                cfg["avatar_hash"] = new_hash
                if not quiet:
                    print(f"[shivaos-account-sync] avatar mis à jour pour {cfg['username']}")
        except Exception as exc:
            if not quiet:
                print(f"[shivaos-account-sync] erreur avatar: {exc}", file=sys.stderr)
    save_cfg(cfg)
    return 0


if __name__ == "__main__":
    raise SystemExit(sync_now(quiet=("--verbose" not in sys.argv)))
