#!/usr/bin/env bash
# Make a self-installing USB stick: the Arch ISO, plus a DOTFILES partition
# holding this repo, and a boot entry that starts bootstrap/live-install.sh.
# ERASES the target device.
#
#   sudo bootstrap/usb/write-usb.sh /dev/sdX [claude-session.tar.gz]
set -euo pipefail
DEV="${1:?usage: sudo write-usb.sh /dev/sdX [claude-session.tar.gz]}"
SESSION="${2:-}"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ISO="${ISO:-$(ls "${VM_DIR:-/home/${SUDO_USER:-$USER}/.cache/dotfiles-vm}"/archlinux-*-x86_64.iso | tail -1)}"

[[ $EUID -eq 0 ]] || { echo "run with sudo" >&2; exit 1; }
[[ "$(lsblk -dno RM,TYPE "$DEV" | tr -s ' ' | sed 's/^ //')" == "1 disk" ]] || { echo "$DEV is not a removable disk; refusing" >&2; exit 1; }
lsblk -o NAME,SIZE,MODEL,LABEL "$DEV"
read -rp "Erase $DEV and write $(basename "$ISO")? [y/N] " a; [[ "$a" == y ]]

umount "$DEV"?* 2>/dev/null || true
wipefs -aq "$DEV"
dd if="$ISO" of="$DEV" bs=4M conv=fsync status=progress
echo ',,L' | sfdisk --append "$DEV"
partprobe "$DEV"; udevadm settle
mapfile -t parts < <(lsblk -lnpo NAME "$DEV" | tail -n +2)
mkfs.ext4 -q -F -L DOTFILES "${parts[2]}"

mnt="$(mktemp -d)"
mount "${parts[2]}" "$mnt"
"$REPO/bootstrap/usb/payload.sh" "$mnt" "$SESSION"
umount "$mnt"
mount "${parts[1]}" "$mnt"
"$REPO/bootstrap/usb/payload.sh" --boot-entry "$mnt"
sync; umount "$mnt"; rmdir "$mnt"
echo "Done. Boot from $DEV and the installer starts by itself."
