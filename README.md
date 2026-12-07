# Steven's Dotfiles

Intended to get me up and running on a new machine quickly.

There are 3 main components:
* Arch Install: `bootstrap/`
  * `bootstrap.sh` to set up a fresh install
  * USB media script
  * VM test harness
* Software manifest: scattered `packages.toml` managed by [metapac](https://github.com/ripytide/metapac)
    * Dev toolchains (e.g Go, Rust, Flutter, Python, JavaScript, etc.)
    * Desktop environment (shell, window manager, greeter, pinyin ime, etc)
    * Day-to-day utilities (terminal, rg, btop, gh, etc.)
    * Run `metapac sync` to install new things from the repo.
    * Never run `metapac clean` - it will probably remove a lot of things you don't want to remove.
* Configs: managed with `dotbot/` to symlink
  * Desktop enviornment and window manager with my muscle memory.
  * Neovim with my preferred plugins and keybinds
  * zsh
  * more

## Layout

The config is separated into layers. When installing, every layer is applied,
plus the one directory in `hosts/` for the machine.

A layer is a directory with any of:

| file            | what it is                                                        |
| --------------- | ----------------------------------------------------------------- |
| `links.yaml`    | [dotbot](https://github.com/anishathalye/dotbot) config: symlinks |
| `packages.toml` | [metapac](https://github.com/ripytide/metapac) group file         |
| `system.sh`     | root-owned config (`/etc`), run with sudo by `bootstrap.sh`       |


## New Machine

1. (Optional) Create bootable install media with EndevourOS and this bootstrap:

   ```shell
   sudo bootstrap/usb/write-usb.sh /dev/sda-whatever
   ```

You can also install your preferred arch distro.

2. Once you boot into the OS for the first time, clone this repo or use the copy of it on your install media:

```shell
# from the install media
cp -r /run/media/$USER/DOTFILES/dotfiles ~ && ~/dotfiles/bootstrap/bootstrap.sh thinkpad

# or from GitHub
curl -fsSL https://raw.githubusercontent.com/stevenctl/dotfiles/master/bootstrap/bootstrap.sh | bash -s -- thinkpad
```

## Syncing New Config

```shell
./sync config      # re-link after adding files (host is remembered)
./sync software    # install packages added to a packages.toml
./sync all         # both
metapac unmanaged  # list what is installed but not in any packages.toml
```

## Testing in a VM

`bootstrap/vm/vm.sh all` runs the whole thing (unattended archinstall, then
`bootstrap.sh vm` against the current working tree) in a QEMU/KVM UEFI VM.
See the header of that script for the other subcommands.

