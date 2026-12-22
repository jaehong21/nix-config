# Nix config

## Install Nix with _Determinate_

```bash
# install nix by Determinate System
# https://github.com/DeterminateSystems/nix-installer
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install --determinate

# to  uninstall
# https://zero-to-nix.com/start/uninstall/
# https://github.com/NixOS/nix/issues/4390#issuecomment-750341014
/nix/nix-installer uninstall
```

## nix-darwin

<https://github.com/LnL7/nix-darwin>

```bash
nix run nix-darwin#darwin-rebuild -- switch --flake . # or `.#jetty`, `<path to flake.nix>#jetty`
darwin-rebuild switch --flake . # if darwin-rebuild installed

# to uninstall
# https://github.com/nix-darwin/nix-darwin?tab=readme-ov-file#uninstalling
sudo nix --extra-experimental-features "nix-command flakes" run nix-darwin#darwin-uninstaller
```

## Home Manager

<https://github.com/nix-community/home-manager>

```bash
# current path with `flake.nix`
nix run nixpkgs#home-manager -- switch --flake . # or `#jetty`, `<path to flake.nix>#jetty`
home-manager switch --flake . # if home-manager installed

# to uninstall
home-manager uninstall
```

### mini1

This remote Mac mini profile assumes Apple silicon, the macOS account
`jaehong21`, and a checkout at `~/.config/nix-config`. Set the hostname and
enable Remote Login separately in macOS. Install Homebrew and the standalone
mise CLI as on mac1. Provision the SOPS age identity at
`~/.config/sops/age/keys.txt` before the first switch. Git uses the same
signing key as mac1, so make it available to GPG before committing.

```bash
export XDG_CONFIG_HOME="$HOME/.config"
cd "$XDG_CONFIG_HOME/nix-config"
nix run nixpkgs#home-manager -- switch --flake .#mini1 -b backup

# In a fresh login shell
brew bundle install --file="$HOME/.config/homebrew/Brewfile"
cd ~
mise install
```

Launch OrbStack once to finish setup. The shared mise configuration installs
the full workstation tool list, including runtimes, coding assistants, Neovim
and zmx. Use `za work` to start or reconnect to a named session. For subsequent
Home Manager updates run `nh home switch -c mini1`.

WireGuard uses `10.77.0.71/32` and `fd77::71/128`. Apply the mesh changes on
`oracle2` for the new peer and on `core1`, `oracle1` and `oracle3` for the
return routes. On mini1, use `wg0 up` and `wg0 status` to check the tunnel.
