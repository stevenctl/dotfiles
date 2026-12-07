#!/usr/bin/env bash
# Test the setup in a throwaway UEFI VM. Nothing here touches real disks.
#
#   vm.sh all [file.iso]     the whole thing: the three steps below, then bootstrap and reboot.
#                            Uses the newest EndeavourOS ISO in $VM_DIR unless one is given.
#
# Install by hand from any installer ISO (EndeavourOS):
#   vm.sh iso <file.iso>     fresh disk, boot the ISO in a window; install as user $VM_USER
#   vm.sh start --gui        boot the installed disk in a window
#   vm.sh enable-ssh         prints one command to paste in the VM so the rest can drive it
#
# Then:
#   vm.sh start [--gui]      boot the installed disk (headless unless --gui)
#   vm.sh bootstrap [host]   copy this working tree in and run bootstrap.sh (default host: vm)
#   vm.sh ssh [cmd...]       shell / command in the running VM
#   vm.sh screenshot <png>   capture the VM's screen
#   vm.sh type <text>        type text into the VM;  vm.sh key <qemu-key>  (e.g. ret, meta_l-ret)
#   vm.sh stop               power off
#
# State lives in $VM_DIR.
# Needs qemu + OVMF: `pacman -S qemu-desktop edk2-ovmf`, or nix (used automatically).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VM_DIR="${VM_DIR:-$HOME/.cache/dotfiles-vm}"
VM_USER="${VM_USER:-$USER}"
SSH_PORT="${VM_SSH_PORT:-2222}"
HTTP_PORT="${VM_HTTP_PORT:-8099}"
DISK="$VM_DIR/disk.qcow2"
mkdir -p "$VM_DIR"

nixbuild() { nix --extra-experimental-features 'nix-command flakes' build --no-link --print-out-paths "$1"; }

find_qemu() {
  if command -v qemu-system-x86_64 >/dev/null; then
    QEMU=qemu-system-x86_64 QEMU_IMG=qemu-img
  else
    local p; p="$(nixbuild nixpkgs#qemu_kvm)"
    QEMU="$p/bin/qemu-system-x86_64" QEMU_IMG="$p/bin/qemu-img"
    # nix's libglvnd does not look in the host's driver dirs; point it at nix's mesa.
    p="$(nixbuild nixpkgs#mesa | head -1)"
    export __EGL_VENDOR_LIBRARY_DIRS="$p/share/glvnd/egl_vendor.d" GBM_BACKENDS_PATH="$p/lib/gbm"
  fi
  if [[ -f /usr/share/edk2/x64/OVMF_CODE.4m.fd ]]; then
    OVMF_CODE=/usr/share/edk2/x64/OVMF_CODE.4m.fd OVMF_VARS=/usr/share/edk2/x64/OVMF_VARS.4m.fd
  else
    local p; p="$(nixbuild nixpkgs#OVMF.fd)"
    OVMF_CODE="$p/FV/OVMF_CODE.fd" OVMF_VARS="$p/FV/OVMF_VARS.fd"
  fi
}

qemu_base() {
  find_qemu
  QEMU_ARGS=(
    -name dotfiles-vm -machine q35,accel=kvm -cpu host -smp 4 -m 6G
    -drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE"
    -drive "if=pflash,format=raw,file=$VM_DIR/OVMF_VARS.fd"
    -drive "if=virtio,format=qcow2,file=$DISK"
    -nic "user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:$SSH_PORT-:22"
    -qmp "unix:$VM_DIR/qmp.sock,server,nowait"
    -pidfile "$VM_DIR/pid"
  )
}

running() { [[ -f "$VM_DIR/pid" ]] && kill -0 "$(cat "$VM_DIR/pid")" 2>/dev/null; }

qmp() { # qmp <command> [json-arguments]
  python3 - "$VM_DIR/qmp.sock" "$1" "${2:-{\}}" <<'EOF'
import json, socket, sys
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); f = s.makefile('rw')
def call(cmd, args=None):
    f.write(json.dumps({'execute': cmd, 'arguments': args or {}}) + '\n'); f.flush()
    while True:
        r = json.loads(f.readline())
        if 'return' in r or 'error' in r:
            return r
f.readline(); call('qmp_capabilities')
r = call(sys.argv[2], json.loads(sys.argv[3]))
if 'error' in r: sys.exit(str(r['error']))
EOF
}

vm_ssh() {
  ssh -p "$SSH_PORT" -i "$VM_DIR/id_ed25519" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -o LogLevel=ERROR -o ConnectTimeout=5 "$VM_USER@127.0.0.1" "$@"
}

wait_ssh() {
  for _ in $(seq 60); do vm_ssh true 2>/dev/null && return; sleep 2; done
  echo "VM did not come up on ssh port $SSH_PORT" >&2; return 1
}

cmd_iso() { # boot an installer ISO in a window, with a fresh disk to install to
  local iso="${1:?usage: vm.sh iso <file.iso>}"
  running && { echo "VM is running; vm.sh stop first" >&2; exit 1; }
  qemu_base
  [[ -f "$VM_DIR/id_ed25519" ]] || ssh-keygen -q -t ed25519 -N '' -f "$VM_DIR/id_ed25519"
  rm -f "$DISK"
  "$QEMU_IMG" create -q -f qcow2 "$DISK" 40G
  cp "$OVMF_VARS" "$VM_DIR/OVMF_VARS.fd"; chmod u+w "$VM_DIR/OVMF_VARS.fd"
  echo "Install to the only disk, creating user '$VM_USER'. Close the window when it is done."
  "$QEMU" "${QEMU_ARGS[@]}" -device virtio-vga-gl -display gtk,gl=on -device qemu-xhci -device usb-tablet \
    -cdrom "$iso" -boot d
}

cmd_enable_ssh() { # the installed system has no sshd or key yet; serve a script that adds them
  local www="$VM_DIR/www"; mkdir -p "$www"
  {
    echo '#!/bin/bash'
    echo 'set -e'
    echo 'sudo pacman -S --needed --noconfirm openssh'
    echo 'install -d -m 700 ~/.ssh'
    echo "echo '$(cat "$VM_DIR/id_ed25519.pub")' >> ~/.ssh/authorized_keys"
    echo 'echo "$USER ALL=(ALL) NOPASSWD: ALL" | sudo tee /etc/sudoers.d/99-vm-nopasswd >/dev/null'
    echo 'sudo systemctl enable --now sshd'
    echo 'echo "ssh ready"'
  } > "$www/ssh.sh"
  python3 -m http.server -d "$www" -b 127.0.0.1 "$HTTP_PORT" >/dev/null 2>&1 &
  local http=$!
  trap "kill $http 2>/dev/null" EXIT
  echo "In a terminal inside the VM, run:"
  echo "    curl -fsS http://10.0.2.2:$HTTP_PORT/ssh.sh | bash"
  echo "waiting for ssh..."
  for _ in $(seq 300); do vm_ssh true 2>/dev/null && { echo "ssh is up"; return; }; sleep 2; done
  echo "gave up waiting" >&2; return 1
}

cmd_start() {
  running && { echo "already running"; return; }
  [[ -f "$DISK" ]] || { echo "no disk; run vm.sh iso <file.iso> first" >&2; exit 1; }
  qemu_base
  # The compositor wants a real GPU, so the guest gets virgl (virtio-vga-gl).
  local display="egl-headless,rendernode=${VM_RENDERNODE:-/dev/dri/renderD128}"
  [[ "${1:-}" == --gui ]] && display="gtk,gl=on"
  "$QEMU" "${QEMU_ARGS[@]}" -device virtio-vga-gl -display "$display" -daemonize \
    -device virtio-keyboard-pci -serial "file:$VM_DIR/serial.log"
  [[ " $* " == *" --no-wait "* ]] && return
  wait_ssh
  echo "up: vm.sh ssh"
}

cmd_stop() {
  running || return 0
  vm_ssh sudo poweroff 2>/dev/null || qmp system_powerdown || true
  for _ in $(seq 30); do running || return 0; sleep 1; done
  kill "$(cat "$VM_DIR/pid")"
}

cmd_bootstrap() {
  local host="${1:-vm}"
  wait_ssh
  # The working tree as it is now, committed or not.
  vm_ssh 'rm -rf ~/dotfiles && mkdir ~/dotfiles'
  tar -C "$REPO" -cf - . | vm_ssh 'tar -C ~/dotfiles -xf -'
  vm_ssh "bash ~/dotfiles/bootstrap/bootstrap.sh $host"
}

cmd_all() {
  local iso="${1:-$(ls -t "$VM_DIR"/EndeavourOS_*.iso 2>/dev/null | head -1 || true)}"
  [[ -f "$iso" ]] || { echo "no ISO: pass one, or put an EndeavourOS ISO in $VM_DIR" >&2; exit 1; }
  # A disk that already holds an install is kept, so a run that was interrupted
  # after the installer can be picked up again. VM_FRESH=1 starts over.
  if [[ -z "${VM_FRESH:-}" && -f "$DISK" && "$(stat -c %s "$DISK")" -gt $((1 << 30)) ]]; then
    echo "== 1/4  Keeping the existing install on $DISK (VM_FRESH=1 to redo it)."
  else
    echo "== 1/4  Installer. In the window: online install, no desktop, erase the disk, user '$VM_USER'."
    echo "        Close the window when the install has finished."
    cmd_iso "$iso"
  fi
  echo "== 2/4  Booting the installed system. Log in as '$VM_USER' in the window."
  running || cmd_start --gui --no-wait
  echo "== 3/4  Access"
  cmd_enable_ssh
  echo "== 4/4  bootstrap.sh ${VM_HOST:-vm}"
  cmd_bootstrap "${VM_HOST:-vm}"
  cmd_stop; cmd_start --gui
  echo "rebooted into the finished system"
}

case "${1:-}" in
  all) shift; cmd_all "$@" ;;
  iso) shift; cmd_iso "$@" ;;
  enable-ssh) cmd_enable_ssh ;;
  start) shift; cmd_start "$@" ;;
  stop) cmd_stop ;;
  bootstrap) shift; cmd_bootstrap "$@" ;;
  ssh) shift; vm_ssh "$@" ;;
  screenshot)
    # QEMU cannot dump a virgl scanout, so once the desktop is up use grim.
    out="$(realpath "${2:?png path}")"
    qmp screendump "{\"filename\": \"$out\", \"format\": \"png\"}" 2>/dev/null ||
      vm_ssh 'export XDG_RUNTIME_DIR=/run/user/$UID; export WAYLAND_DISPLAY=$(basename "$(ls $XDG_RUNTIME_DIR/wayland-* | grep -v lock | head -1)");
              grim -' > "$out" ;;
  type)
    python3 - "${2:?text}" <<'EOF' | while read -r k; do qmp send-key "{\"keys\": [$k]}"; done
import sys
names = {' ': 'spc', '-': 'minus', '.': 'dot', '/': 'slash', '\n': 'ret', '=': 'equal', ',': 'comma', ';': 'semicolon'}
shifted = {'_': 'minus', ':': 'semicolon', '~': 'grave_accent', '|': 'backslash', '"': 'apostrophe', '>': 'dot', '&': '7', '!': '1'}
q = lambda n: '{"type": "qcode", "data": "%s"}' % n
for c in sys.argv[1]:
    if c in shifted: print(q('shift') + ', ' + q(shifted[c]))
    elif c.isupper(): print(q('shift') + ', ' + q(c.lower()))
    else: print(q(names.get(c, c)))
EOF
    ;;
  key)
    keys="$(python3 -c 'import sys; print(", ".join("{\"type\": \"qcode\", \"data\": \"%s\"}" % k for k in sys.argv[1].split("-")))' "${2:?key}")"
    qmp send-key "{\"keys\": [$keys]}" ;;
  *) sed -n "2,18p" "$0" >&2; exit 1 ;;
esac
