#!/usr/bin/env bash
# Root-owned config for the desktop session. Run as root by bootstrap.sh.
set -euo pipefail

# greetd is the login screen, unless the system already has a display manager
# (a distro that ships sddm, say); that one can start the session just as well.
# -e, not -f: -f prints the path even when there is no display manager at all.
dm="$(readlink -e /etc/systemd/system/display-manager.service 2>/dev/null || true)"
if [[ -n "$dm" && "$dm" != */greetd.service ]]; then
  echo "keeping existing display manager: $(basename "$dm")"
  exit 0
fi

install -Dm644 /dev/stdin /etc/greetd/config.toml <<'TOML'
[terminal]
vt = 1

[default_session]
# F3 picks the session: Mango, or i3 if that layer is installed
command = "tuigreet --time --remember --remember-session --sessions /usr/share/wayland-sessions:/usr/share/xsessions"
user = "greeter"
TOML
systemctl enable greetd.service

# Unlock the GNOME keyring with the login password, so nothing asks for a
# separate keyring password on first use.
pam=/etc/pam.d/greetd
grep -q pam_gnome_keyring "$pam" || cat >> "$pam" <<'PAM'
auth       optional     pam_gnome_keyring.so
session    optional     pam_gnome_keyring.so auto_start
PAM
