{ ... }:

{
  # Run `brew bundle install --file="$HOME/.config/homebrew/Brewfile"` manually.
  # Home Manager only manages the Brewfile symlink to the generated Nix store file.
  home.file.".config/homebrew/Brewfile".text = ''
    tap "steipete/tap"

    brew "create-dmg"
    brew "wireguard-tools" # wg, wg-quick (+ wireguard-go); coexists with NetworkExtension VPNs

    cask "tinycast"
    cask "orbstack"
    cask "hammerspoon"
    # cask "codex"
    # cask "claude-code"
    cask "steipete/tap/codexbar"
    cask "voiceink"
  '';
}
