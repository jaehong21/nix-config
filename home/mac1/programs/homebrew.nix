{ ... }:

{
  # NOTE: need to run `brew` command manually.
  # below is for Brewfile management.
  #
  # need SSH Authentication keys configured in "https://github.com/settings/keys"
  # brew trust --tap channel-io/tap
  # export HOMEBREW_GITHUB_API_TOKEN="$(gh auth token --hostname github.com 2>/dev/null || true)"
  #
  home.file.".config/homebrew/Brewfile".text = ''
    # tap "channel-io/tap", "git@github.com:channel-io/homebrew-tap.git"
    tap "steipete/tap"
    tap "jaehong21/tap"

    cask "tinycast"
    cask "orbstack"
    cask "hammerspoon"
    cask "iina"
    cask "betterdisplay"
    # cask "openlogi"
    cask "scroll-reverser"
    # cask "cleanmymac-cli"
    cask "ardia-browser/tap/ardia"

    brew "create-dmg"
    brew "wireguard-tools"

    cask "opencode-desktop"
    # cask "voiceink"
    cask "anomalyco/tap/hex"
    cask "jaehong21/tap/daylite" # auto_updates; no greedy
  '';

  # home.activation.brewBundle = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
  #   "$brew_bin" update
  #   "$brew_bin" bundle install --file="${brewfilePath} --upgrade"
  #   "$brew_bin" bundle cleanup --file="${brewfilePath} --force --all"
  # '';
}
