#!/usr/bin/env bash
# First-boot setup for a fresh Arch-based install. Run as your user (not root):
#
#   curl -fsSL https://raw.githubusercontent.com/stevenctl/dotfiles/master/bootstrap/bootstrap.sh | bash -s -- <host>
#
# <host> is a directory in hosts/ (thinkpad, desktop, vm; `other` for a machine
# without one). Works on plain Arch and on EndeavourOS. Safe to re-run.
set -euo pipefail

HOST="${1:?usage: bootstrap.sh <host>}"
REPO="${DOTFILES_REPO:-https://github.com/stevenctl/dotfiles}"
BRANCH="${DOTFILES_BRANCH:-master}"
DIR="$HOME/dotfiles"

if [[ $EUID -eq 0 ]]; then
  echo "run as your user, not root (sudo is used where needed)" >&2
  exit 1
fi

# rustup goes in first: metapac is built with cargo, and letting makepkg pull in
# the `rust` package for that would conflict with rustup later.
sudo pacman -Syu --needed --noconfirm git base-devel rustup
rustup toolchain list | grep -q stable || rustup default stable

if ! command -v paru >/dev/null; then
  tmp="$(mktemp -d)"
  git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
  (cd "$tmp/paru-bin" && makepkg -si --noconfirm)
  rm -rf "$tmp"
fi

command -v metapac >/dev/null || paru -S --needed --noconfirm metapac

[[ -d "$DIR" ]] || git clone --branch "$BRANCH" "$REPO" "$DIR"

links_ok=1
METAPAC_FLAGS=--no-confirm "$DIR/sync" all "$HOST" || { [[ $? -eq 3 ]] && links_ok=0 || exit 1; }

while read -r layer; do
  if [[ -x "$DIR/$layer/system.sh" ]]; then
    echo "==> $layer/system.sh"
    sudo "$DIR/$layer/system.sh"
  fi
done < <("$DIR/sync" layers "$HOST")

(( links_ok )) || echo "Some config files were not linked; scroll up, fix, then run: $DIR/sync config"
echo "Done. Reboot to land in the desktop."
