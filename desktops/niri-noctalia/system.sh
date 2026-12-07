#!/usr/bin/env bash
# Root-owned config for the niri session. Run as root by bootstrap.sh.
set -euo pipefail

install -Dm644 /dev/stdin /etc/greetd/config.toml <<'TOML'
[terminal]
vt = 1

[default_session]
command = "tuigreet --time --remember --cmd niri-session"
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
