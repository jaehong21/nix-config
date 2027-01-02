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
nix run nix-darwin#darwin-rebuild -- switch --flake . # or `.#mac1`, `<path to flake.nix>#mac1`
darwin-rebuild switch --flake . # if darwin-rebuild installed

# to uninstall
# https://github.com/nix-darwin/nix-darwin?tab=readme-ov-file#uninstalling
sudo nix --extra-experimental-features "nix-command flakes" run nix-darwin#darwin-uninstaller
```

## Home Manager

<https://github.com/nix-community/home-manager>

```bash
# current path with `flake.nix`
nix run nixpkgs#home-manager -- switch --flake . # or `#mac1`, `<path to flake.nix>#mac1`
home-manager switch --flake . # if home-manager installed

# to uninstall
home-manager uninstall
```

### mini1

This remote Mac mini profile assumes Apple silicon, the macOS account
`jaehong21`, and a checkout at `~/.config/nix-config`. Set the hostname and
enable Remote Login separately in macOS. Install Homebrew and the standalone
mise CLI as on mac1. Provision the SOPS age identity at
`~/.config/sops/age/keys-pq.txt` (generated with `age-keygen -pq`) before the first switch. Git uses the same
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

### desk1 (Omarchy)

Arch packages provide the Nix daemon and the boot-time `wg-quick@wg0` service.
Home Manager manages the WireGuard configuration and `nh` without taking over
Omarchy's Bash configuration.

```bash
sudo pacman -S --needed nix wireguard-tools
sudo systemctl enable --now nix-daemon.socket
export NIX_CONFIG="experimental-features = nix-command flakes"
nix store info --store daemon
git clone https://github.com/jaehong21/nix-config.git ~/.config/nix-config
cd ~/.config/nix-config
```

Provision the same primary SOPS age identity as mac1 at
`~/.config/sops/age/keys-pq.txt` (mode `0600`, generated with `age-keygen -pq`) before the first switch.
The desk1 profile loads `wireguard/desk1/private_key` and
`wireguard/oracle2/endpoint` from `secrets/encrypted.yaml`.

```bash
# Bootstrap once from the pinned flake.
generation=$(nix build --no-link --print-out-paths .#homeConfigurations.desk1.activationPackage)
"$generation/activate"

# Subsequent switches, from any directory:
nh home switch
wg0 status
```

The switch uses sudo on first install and when the tunnel configuration changes.
It installs a root-owned `0600` copy in `/etc/wireguard/wg0.conf` so the tunnel
can start before login. Use the LAN for changes that may interrupt mesh SSH.
The mesh addresses are `10.77.0.41/32` and `fd77::41/128` via `oracle2`.

#### T3 Code and OpenBot on multiple monitors

Home Manager wraps the regular T3 Code and OpenBot menu entries on desk1.
Launching an existing window focuses it on the same monitor or moves it
to the active workspace when it is on another monitor (including VNC).
Links, direct AppImage calls, OpenBot X11 and browsers keep their normal behavior.
If an app install or update replaces its desktop entry, run
`bash ~/.config/nix-config/home/desk1/launch-here --install` or `nh home switch`.
