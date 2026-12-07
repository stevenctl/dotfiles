# Steven's Dotfiles

Intended to get me up and running on a new machine quickly.

There are 3 main components:

* Install: `bootstrap/`
  * `bootstrap.sh`: one command that sets up a freshly installed Arch-based system
  * USB media script (EndeavourOS plus a copy of this repo)
  * VM test harness
* Software manifest: `packages.toml` files, managed by [metapac](https://github.com/ripytide/metapac)
  * Dev toolchains (Go, Rust, Flutter, Python, JavaScript, etc.)
  * Desktop environment (shell, window manager, greeter, pinyin IME, etc.)
  * Day-to-day utilities (terminal, rg, btop, gh, etc.)
* Configs: symlinked by [dotbot](https://github.com/anishathalye/dotbot)
  * Desktop environment and window manager with my muscle memory
  * Neovim with my preferred plugins and keybinds
  * zsh
  * more

## Layout

The repo is separated into layers. A layer is any directory with one of:

| file            | what it is                                                  |
| --------------- | ----------------------------------------------------------- |
| `links.yaml`    | dotbot config: symlinks                                     |
| `packages.toml` | metapac group file                                          |
| `system.sh`     | root-owned config (`/etc`), run with sudo by `bootstrap.sh` |

Every layer is applied on every machine. `hosts/` is the exception: it holds
hacks for machines I own, and only the chosen one is applied (`other` for a
machine without its own).

## New Machine

1. (Optional) Create bootable install media with EndeavourOS and a copy of this repo:

   ```shell
   sudo bootstrap/usb/write-usb.sh /dev/sdX
   ```

   Any other way of installing an Arch-based distro works too.

2. Install the OS. No desktop is needed; this repo brings its own.

3. On first boot, run the bootstrap with the name of a directory in `hosts/`.
   From the copy on the install media:

   ```shell
   cp -r /run/media/$USER/DOTFILES/dotfiles ~ && ~/dotfiles/bootstrap/bootstrap.sh thinkpad
   ```

   or straight from GitHub:

   ```shell
   curl -fsSL https://raw.githubusercontent.com/stevenctl/dotfiles/master/bootstrap/bootstrap.sh | bash -s -- thinkpad
   ```

4. Reboot into the login screen.

## Syncing New Config

```shell
./sync config      # re-link config files after adding one to a links.yaml
./sync software    # install packages added to a packages.toml
./sync all         # both
metapac unmanaged  # list what is installed but not in any packages.toml
```

The host is remembered after the first run; pass it as a second argument to
change it (`./sync all desktop`).

Never run `metapac clean`. It uninstalls everything `metapac unmanaged` prints,
not only packages that were once listed here.

## Testing in a VM

`bootstrap/vm/vm.sh all` runs an unattended plain-Arch install and then
`bootstrap.sh vm` against the current working tree, in a QEMU/KVM UEFI VM.
`vm.sh iso <file.iso>` boots any installer ISO in a window for installing by
hand. See the header of that script for the other subcommands.
