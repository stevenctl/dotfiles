# Steven's Dotfiles

Intended to get me up and running on a new machine quickly.

There are 3 main components:
* Arch Install: `bootstrap/`
  * archinstall confg + lightweight menu
  * USB media script
  * VM test harness
* Software manifest: scattered `packages.toml` managed by [metapac]()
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


Arch Linux + [MangoWM](https://mangowm.github.io) + [Noctalia](https://noctalia.dev), split into layers so
each machine picks what it needs.

**Note:** This is tailored to my own preferences. Read it before you run it.

## Layout

```
base/        what archinstall installs (so metapac never removes it)
core/        day-to-day software: zsh, kitty, git, docker, go, rust, node, k8s, fcitx5
nvim/        neovim config and the tools it shells out to
dev/         flutter/ (Android + Flutter toolchain deps and SDK setup script)
games/       steam
desktops/    mango/ (compositor), noctalia/ (shell);
             i3/ (X11 fallback: the old Manjaro config, untested on Arch)
hosts/       thinkpad/, desktop/, vm/ : hardware packages and fixes for one machine
bootstrap/   archinstall config, first-boot script, VM test harness
```

A layer is a directory with any of:

| file            | what it is                                                        |
| --------------- | ----------------------------------------------------------------- |
| `links.yaml`    | [dotbot](https://github.com/anishathalye/dotbot) config: symlinks |
| `packages.toml` | [metapac](https://github.com/ripytide/metapac) group file         |
| `system.sh`     | root-owned config (`/etc`), run with sudo by `bootstrap.sh`       |

Every machine gets the layers in `./layers`, then its own `hosts/<name>` directory.

## New machine

1. Make the stick (erases it; uses the ISO that `vm.sh` downloaded):

   ```shell
   sudo bootstrap/usb/write-usb.sh /dev/sdX
   ```

2. Boot it. The installer starts by itself: it asks for Wi-Fi if there is no
   network, which machine this is, which disk to erase, and a user and
   password. It shows what will be erased and makes you type the disk name
   before touching anything. Then it installs Arch and runs
   `bootstrap/bootstrap.sh` for the chosen host.

3. Remove the stick and reboot into the greeter.

Both `linux` and `linux-lts` are installed; if a new kernel misbehaves, pick the
LTS entry in the boot menu. Cancelling the installer leaves you in the Arch live
shell, which is also the rescue environment.

To set up an already-installed Arch instead:

```shell
curl -fsSL https://raw.githubusercontent.com/stevenctl/dotfiles/master/bootstrap/bootstrap.sh | bash -s -- thinkpad
```

## Day to day

```shell
./install          # re-link after adding files (host is remembered)
metapac sync       # install packages added to a packages.toml
metapac unmanaged  # list what is installed but not in any packages.toml
```

`metapac clean` uninstalls everything `unmanaged` prints, not only packages
that were once listed here. Nothing in this repo runs it. Read the list first
if you ever do.

## Testing in a VM

`bootstrap/vm/vm.sh all` runs the whole thing (unattended archinstall, then
`bootstrap.sh vm` against the current working tree) in a QEMU/KVM UEFI VM.
See the header of that script for the other subcommands.

## Keys

`Mod` is Super. The full list is `desktops/mango/config.conf`.

| keys                        | action                                         |
| --------------------------- | ---------------------------------------------- |
| `Mod+Return`                | kitty (`Shift`: floating)                      |
| `Mod+D`                     | launcher                                       |
| `Mod+C` / `Mod+N` / `Mod+A` | Chrome / file browser / control center         |
| `Mod+H/J/K/L`               | focus                                          |
| `Mod+Shift+H/J/K/L`         | move / reorder                                 |
| `Mod+Ctrl+H/J/K/L`          | focus another monitor (`Shift`: send window)   |
| `Mod+1..9,0`                | workspace (again to go back)                   |
| `Mod+Shift+1..9,0`          | send window to workspace                       |
| `Mod+Ctrl+1..9,0`           | send window to workspace and follow            |
| `Mod+E`                     | cycle layout: fair, master left/right, scroller |
| `Mod+Shift+S`               | layout menu                                    |
| `Mod+F` / `Mod+Shift+F`     | maximize / fullscreen                          |
| `Mod+T`, `Mod+Shift+Space`  | toggle floating                                |
| `Mod+-` / `Mod+Shift+-`     | show scratchpad / send window to scratchpad    |
| `Mod+R`                     | cycle width (scroller)                         |
| `Mod+Q`                     | close window                                   |
| `Mod+B`                     | show / hide the bar                            |
| `Mod+Escape`                | lock                                           |
| `Print` / `Ctrl+Print`      | screenshot region / screen                     |
| `Mod+Shift+R` / `Mod+Shift+E` | reload config / log out (asks first)         |
