# Steven's Dotfiles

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
desktops/    mango/ (compositor), noctalia/ (shell), dux/ (alternative shell);
             i3/ (X11 fallback, not yet updated), yabai/ (macOS)
session/     standalone launcher/lock/notifications for a bare compositor
hosts/       thinkpad/, desktop/, vm/ : hardware packages and the list of layers
bootstrap/   archinstall config, first-boot script, VM test harness
```

A layer is a directory with any of:

| file            | what it is                                                        |
| --------------- | ----------------------------------------------------------------- |
| `links.yaml`    | [dotbot](https://github.com/anishathalye/dotbot) config: symlinks |
| `packages.toml` | [metapac](https://github.com/ripytide/metapac) group file         |
| `system.sh`     | root-owned config (`/etc`), run with sudo by `bootstrap.sh`       |

A host is `hosts/<name>/layers`: the layers to apply, one per line.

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
metapac clean      # remove packages no longer listed (asks first)
```

## Switching shells and sessions

- Session: the login screen offers every installed session (Mango; i3 once
  that layer is in use).
- Shell: `desktop-shell use dux` or `desktop-shell use noctalia` swaps the bar,
  launcher and lock screen on the spot and remembers the choice.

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
| `Mod+Shift+R` / `Mod+Shift+E` | reload config / log out                      |
