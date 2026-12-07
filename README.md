# Steven's Dotfiles

Arch Linux + [niri](https://github.com/YaLTeR/niri) + [Noctalia](https://noctalia.dev), split into layers so
each machine picks what it needs.

**Note:** This is tailored to my own preferences. Read it before you run it.

## Layout

```
base/        what archinstall installs (so metapac never removes it)
core/        day-to-day software: zsh, kitty, git, docker, go, rust, node, k8s, fcitx5
nvim/        neovim config and the tools it shells out to
dev/         flutter/ (Android + Flutter toolchain deps and SDK setup script)
games/       steam
desktops/    niri-noctalia/ (current); i3/, hyprland/, sway/, yabai/ (archived)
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

1. Boot the Arch ISO and install the base system. The config has no disk layout
   and no credentials, so archinstall asks for those:

   ```shell
   archinstall --config-url https://raw.githubusercontent.com/stevenctl/dotfiles/master/bootstrap/user_configuration.json
   ```

2. Reboot, log in as your user, and run:

   ```shell
   curl -fsSL https://raw.githubusercontent.com/stevenctl/dotfiles/master/bootstrap/bootstrap.sh | bash -s -- thinkpad
   ```

   This installs paru and metapac, clones this repo to `~/dotfiles`, links the
   host's layers, installs their packages, and runs their `system.sh`.

3. Reboot into the greeter and log in to niri.

## Day to day

```shell
./install          # re-link after adding files (host is remembered)
metapac sync       # install packages added to a packages.toml
metapac clean      # remove packages no longer listed (asks first)
```

## Testing in a VM

`bootstrap/vm/vm.sh all` runs the whole thing (unattended archinstall, then
`bootstrap.sh vm` against the current working tree) in a QEMU/KVM UEFI VM.
See the header of that script for the other subcommands.

## niri keys

`Mod` is Super. `Mod+Shift+/` shows the full list.

| keys                        | action                                         |
| --------------------------- | ---------------------------------------------- |
| `Mod+Return`                | kitty                                          |
| `Mod+D` / `Mod+Space`       | launcher                                       |
| `Mod+H/J/K/L`               | focus                                          |
| `Mod+Ctrl+H/J/K/L`          | move                                           |
| `Mod+1..9`                  | workspace (again to go back)                   |
| `Mod+Shift+1..9`            | send column to workspace                       |
| `Mod+Ctrl+1..9`             | send column to workspace and follow            |
| `Mod+F` / `Mod+Shift+F`     | maximize to edges / fullscreen                 |
| `Mod+T`                     | toggle floating                                |
| `Mod+-` / `Mod+Shift+-`     | show scratchpad / send window to scratchpad    |
| `Mod+R`                     | cycle column width                             |
| `Mod+Q`                     | close window                                   |
| `Mod+Escape`                | lock                                           |
