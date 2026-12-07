#!/usr/bin/env bash
# Fill the two writable partitions of the stick. Split out of write-usb.sh so
# an existing stick can be refreshed without rewriting the ISO.
#
#   payload.sh <DOTFILES mountpoint> [claude-session.tar.gz]
#   payload.sh --boot-entry <ARCHISO_EFI mountpoint>
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

if [[ "$1" == --boot-entry ]]; then
  # cow_label makes the live system overlay <DOTFILES>/live/upperdir onto /,
  # which is how /autoinstall.sh comes to exist; script= runs it on tty1.
  entry="$2/loader/entries/01-archiso-linux.conf"
  sed -i -E 's/ (cow_label|cow_directory|script)=[^ ]*//g; /^options/ s|[[:space:]]*$| cow_label=DOTFILES cow_directory=live script=/autoinstall.sh|' "$entry"
  sed -i 's/^timeout .*/timeout 3/' "$2/loader/loader.conf"
  exit 0
fi

dst="$1" session="${2:-}"
rm -rf "$dst/dotfiles" "$dst/live"
git clone -q "$REPO" "$dst/dotfiles"
git -C "$dst/dotfiles" remote set-url origin https://github.com/stevenctl/dotfiles
git -C "$dst/dotfiles" submodule update -q --init --recursive
[[ -n "$session" ]] && cp "$session" "$dst/claude-session.tar.gz"

mkdir -p "$dst/live/upperdir"
cat > "$dst/live/upperdir/autoinstall.sh" <<'SH'
#!/bin/bash
exec bash /run/archiso/cowspace/dotfiles/bootstrap/live-install.sh
SH
chmod +x "$dst/live/upperdir/autoinstall.sh"
# live/ must stay root-owned: its upperdir becomes the live system's /.
