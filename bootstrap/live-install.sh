#!/usr/bin/env bash
# Guided install, started automatically when the USB stick made by
# bootstrap/usb/write-usb.sh boots. Asks a few questions, shows exactly what
# will be erased, then installs Arch and runs bootstrap.sh for the chosen host.
#
# Nothing is written to any disk until the final confirmation.
set -euo pipefail

USB="${USB:-/run/archiso/cowspace}"   # the stick's DOTFILES partition
REPO="$USB/dotfiles"
TITLE="Arch + MangoWM install"

die() { echo; echo "!! $*" >&2; echo "You are in the live system's shell. Re-run with: /autoinstall.sh"; exit 1; }
trap 'die "stopped at line $LINENO"' ERR

msg()   { whiptail --title "$TITLE" --msgbox "$1" 0 0; }
input() { whiptail --title "$TITLE" --inputbox "$1" 0 60 "${2:-}" 3>&1 1>&2 2>&3; }
pass()  { whiptail --title "$TITLE" --passwordbox "$1" 0 60 3>&1 1>&2 2>&3; }
menu()  { local text="$1"; shift; whiptail --title "$TITLE" --menu "$text" 0 0 0 "$@" 3>&1 1>&2 2>&3; }
online() { curl -fsS --max-time 6 -o /dev/null https://archlinux.org; }

[[ -d "$REPO" ]] || die "no dotfiles at $REPO"

# ── network ──────────────────────────────────────────────────────────────────
WIFI_SSID="" WIFI_PSK=""
for _ in 1 2 3 4 5; do online && break; sleep 2; done
while ! online; do
  dev="$(for d in /sys/class/net/*/wireless; do [[ -e "$d" ]] && basename "$(dirname "$d")"; done | head -1)"
  if [[ -z "$dev" ]]; then
    msg "No network, and no Wi-Fi adapter found.\n\nPlug in ethernet, then press Enter to retry."
    continue
  fi
  iwctl station "$dev" scan 2>/dev/null || true
  sleep 4
  mapfile -t ssids < <(iw dev "$dev" scan 2>/dev/null | sed -n 's/^\tSSID: //p' | grep -v '^$' | sort -u)
  items=(); for s in "${ssids[@]}"; do items+=("$s" ""); done
  items+=("(rescan)" "")
  WIFI_SSID="$(menu "No network yet. Pick a Wi-Fi network:" "${items[@]}")" || die "cancelled"
  [[ "$WIFI_SSID" == "(rescan)" ]] && continue
  WIFI_PSK="$(pass "Password for $WIFI_SSID:")" || continue
  iwctl --passphrase "$WIFI_PSK" station "$dev" connect "$WIFI_SSID" || true
  for _ in $(seq 10); do online && break; sleep 2; done
done

# ── which machine ────────────────────────────────────────────────────────────
items=(); for h in "$REPO"/hosts/*/; do h="$(basename "$h")"; [[ "$h" == other ]] || items+=("$h" ""); done
items+=("other" "none of these: no machine-specific fixes")
HOST="$(menu "Which machine is this?" "${items[@]}")" || die "cancelled"

# ── which disk ───────────────────────────────────────────────────────────────
usb_disk="$(lsblk -no PKNAME "$(findmnt -no SOURCE "$USB")" 2>/dev/null | head -1 || true)"
describe() { # what is on this disk right now, in a few words
  local d="$1" out
  out="$(lsblk -rno FSTYPE,LABEL "/dev/$d" | awk 'NF {print $1 ($2 ? "(" $2 ")" : "")}' | sort -u | paste -sd' ')"
  [[ -n "$out" ]] && echo "$out" || echo "empty"
}
has_windows() { lsblk -rno FSTYPE "/dev/$1" | grep -qiE 'ntfs|bitlocker'; }
items=()
while read -r name size type model; do
  [[ "$type" == disk && "$name" != "$usb_disk" && "$name" != zram* ]] || continue
  label="$size  ${model:-unknown}  [$(describe "$name")]"
  has_windows "$name" && label="!! WINDOWS !!  $label"
  items+=("$name" "$label")
done < <(lsblk -dno NAME,SIZE,TYPE,MODEL)
[[ ${#items[@]} -gt 0 ]] || die "no disks found to install to"
DISK="$(menu "Install to which disk? The WHOLE disk will be erased.\n(The USB stick is not listed.)" "${items[@]}")" || die "cancelled"

# ── user ─────────────────────────────────────────────────────────────────────
USERNAME="$(input "Username:" "landow")" || die "cancelled"
HOSTNAME_="$(input "Hostname:" "$HOST")" || die "cancelled"
while :; do
  p1="$(pass "Password for $USERNAME (also used for sudo):")" || die "cancelled"
  p2="$(pass "Again:")" || die "cancelled"
  [[ -n "$p1" && "$p1" == "$p2" ]] && break
  msg "Passwords were empty or did not match."
done

# ── confirm ──────────────────────────────────────────────────────────────────
summary="This will ERASE EVERYTHING on:

$(lsblk -o NAME,SIZE,FSTYPE,LABEL,MODEL "/dev/$DISK")

and install Arch for user '$USERNAME' as host '$HOSTNAME_' (machine: $HOST)."
has_windows "$DISK" && summary+="

!! This disk contains a Windows (NTFS/BitLocker) partition. It will be destroyed. !!"
whiptail --title "$TITLE" --defaultno --yesno "$summary\n\nContinue?" 0 0 || die "cancelled; nothing was changed"
typed="$(input "Last check. Type the disk name ($DISK) to erase it:")" || die "cancelled; nothing was changed"
[[ "$typed" == "$DISK" ]] || die "'$typed' is not '$DISK'; nothing was changed"

# ── install the base system ──────────────────────────────────────────────────
work="$(mktemp -d)"
python3 - "$REPO/bootstrap/user_configuration.json" "$work" "/dev/$DISK" "$(blockdev --getsize64 "/dev/$DISK")" "$HOSTNAME_" "$USERNAME" "$p1" <<'EOF'
import json, sys, uuid
base, work, dev, size_bytes, hostname, user, password = sys.argv[1:]
cfg = json.load(open(base))
sect = {'unit': 'B', 'value': 512}
def size(v): return {'sector_size': sect, 'unit': 'MiB', 'value': v}
def part(fs, mnt, start, length, flags):
    return {'btrfs': [], 'dev_path': None, 'flags': flags, 'fs_type': fs, 'mount_options': [],
            'mountpoint': mnt, 'obj_id': str(uuid.uuid4()), 'start': size(start),
            'size': size(length), 'status': 'create', 'type': 'primary'}
total = int(size_bytes) // 2**20
# 1 GiB ESP, the rest ext4; a few MiB are left at the end for the backup GPT.
cfg['disk_config'] = {'config_type': 'default_layout', 'device_modifications': [{
    'device': dev, 'wipe': True,
    'partitions': [part('fat32', '/boot', 1, 1024, ['boot', 'esp']),
                   part('ext4', '/', 1025, total - 1025 - 8, [])]}]}
cfg['hostname'] = hostname
json.dump(cfg, open(f'{work}/config.json', 'w'), indent=2)
json.dump({'users': [{'username': user, '!password': password, 'sudo': True}]}, open(f'{work}/creds.json', 'w'))
EOF

clear
echo "==> Installing the base system to /dev/$DISK"
archinstall --config "$work/config.json" --creds "$work/creds.json" --silent \
  || die "archinstall failed; see /var/log/archinstall/install.log"
rm -rf "$work"

# ── first-boot setup, done now so the first boot lands in the desktop ────────
MNT=/mnt
mountpoint -q "$MNT" || die "expected the new system mounted at $MNT"
home="$MNT/home/$USERNAME"

cp -a "$REPO" "$home/dotfiles"
if [[ -f "$USB/claude-session.tar.gz" ]]; then
  proj="$home/.claude/projects/$(echo "/home/$USERNAME/dotfiles" | tr / -)"
  mkdir -p "$proj"
  tar -C "$proj" -xzf "$USB/claude-session.tar.gz"
fi
arch-chroot "$MNT" chown -R "$USERNAME:$USERNAME" "/home/$USERNAME"

if [[ -n "$WIFI_SSID" ]]; then   # so the installed system is online on first boot
  install -Dm600 /dev/stdin "$MNT/etc/NetworkManager/system-connections/$WIFI_SSID.nmconnection" <<EOF
[connection]
id=$WIFI_SSID
type=wifi

[wifi]
ssid=$WIFI_SSID

[wifi-security]
key-mgmt=wpa-psk
psk=$WIFI_PSK
EOF
fi

echo "==> Setting up packages and dotfiles (this is the long part)"
nopasswd="$MNT/etc/sudoers.d/99-install-nopasswd"
echo "$USERNAME ALL=(ALL) NOPASSWD: ALL" > "$nopasswd"
trap 'rm -f "$nopasswd"' EXIT
if arch-chroot -u "$USERNAME" "$MNT" env HOME="/home/$USERNAME" USER="$USERNAME" LOGNAME="$USERNAME" \
     bash "/home/$USERNAME/dotfiles/bootstrap/bootstrap.sh" "$HOST"; then
  result="Install finished."
else
  result="The base system is installed, but package setup did not finish.
After rebooting, log in on the console and run:
  bash ~/dotfiles/bootstrap/bootstrap.sh $HOST"
fi
rm -f "$nopasswd"
trap - EXIT ERR

echo; echo "$result"
read -rp "Remove the USB stick, then press Enter to reboot. " _
systemctl reboot
