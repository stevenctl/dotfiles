#!/usr/bin/env bash
# Make install media: the EndeavourOS ISO, plus a DOTFILES partition holding a
# copy of this repo so the new machine needs no network to get it.
# ERASES the target device.
#
#   sudo bootstrap/usb/write-usb.sh /dev/sdX [extra-file...]
#
# Extra files are copied next to the repo. Set ISO=/path/to.iso to use another
# image; by default the newest EndeavourOS ISO in ~/.cache/dotfiles-vm is used
# and downloaded first if there is none.
#
# After installing from the stick, on the new machine:
#   cp -r /run/media/$USER/DOTFILES/dotfiles ~ && ~/dotfiles/bootstrap/bootstrap.sh <host>
set -euo pipefail
DEV="${1:?usage: sudo write-usb.sh /dev/sdX [extra-file...]}"; shift
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OWNER="${SUDO_USER:-$USER}"
CACHE="${VM_DIR:-$(getent passwd "$OWNER" | cut -d: -f6)/.cache/dotfiles-vm}"
MIRROR="${EOS_MIRROR:-https://mirror.alpix.eu/endeavouros/iso}"

[[ $EUID -eq 0 ]] || { echo "run with sudo" >&2; exit 1; }
[[ "$(lsblk -dno RM,TYPE "$DEV" | tr -s ' ' | sed 's/^ //')" == "1 disk" ]] || { echo "$DEV is not a removable disk; refusing" >&2; exit 1; }

ISO="${ISO:-$(ls -t "$CACHE"/EndeavourOS_*.iso 2>/dev/null | head -1 || true)}"
if [[ -z "$ISO" ]]; then
  # newest by the date at the end of the name
  name="$(curl -fsSL "$MIRROR/" | grep -oE 'EndeavourOS_[A-Za-z0-9._-]+\.iso' | sort -u |
          awk '{d=$0; sub(/\.iso$/,"",d); sub(/.*-/,"",d); print d, $0}' | sort | tail -1 | cut -d' ' -f2)"
  [[ -n "$name" ]] || { echo "could not find an ISO at $MIRROR; set ISO=" >&2; exit 1; }
  echo "downloading $name"
  sudo -u "$OWNER" mkdir -p "$CACHE"
  sudo -u "$OWNER" curl -fL -o "$CACHE/$name" "$MIRROR/$name"
  (cd "$CACHE" && curl -fsSL "$MIRROR/$name.sha512sum" | sha512sum -c)
  ISO="$CACHE/$name"
fi

lsblk -o NAME,SIZE,MODEL,LABEL "$DEV"
read -rp "Erase $DEV and write $(basename "$ISO")? [y/N] " a; [[ "$a" == y ]]

umount "$DEV"?* 2>/dev/null || true
wipefs -aq "$DEV"
dd if="$ISO" of="$DEV" bs=4M conv=fsync status=progress
before="$(lsblk -lnpo NAME "$DEV" | sort)"
echo ',,L' | sfdisk --append "$DEV"
partprobe "$DEV" || true
udevadm settle
data=""
for _ in $(seq 20); do   # the partition that was not there before
  data="$(comm -13 <(echo "$before") <(lsblk -lnpo NAME "$DEV" | sort) | head -1)"
  [[ -b "$data" ]] && break
  sleep 0.5
done
[[ -b "$data" ]] || { echo "the new partition did not appear on $DEV" >&2; exit 1; }
umount "$data" 2>/dev/null || true
mkfs.ext4 -q -F -L DOTFILES "$data"

mnt="$(mktemp -d)"
mount "$data" "$mnt"
git clone -q "$REPO" "$mnt/dotfiles"
git -C "$mnt/dotfiles" remote set-url origin https://github.com/stevenctl/dotfiles
git -C "$mnt/dotfiles" submodule update -q --init --recursive
for f in "$@"; do cp "$f" "$mnt/"; done
chmod -R a+rX "$mnt"
sync; umount "$mnt"; rmdir "$mnt"
echo "Done. Boot from $DEV, install EndeavourOS, then run bootstrap.sh from the DOTFILES partition."
