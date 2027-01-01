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
    # tap "jaehong21/tap"

    cask "anomalyco/tap/hex"
    cask "ardia-browser/tap/ardia"
    cask "betterdisplay"
    cask "codexbar"
    cask "hammerspoon"
    cask "iina"
    cask "opencode-desktop"
    cask "orbstack"
    cask "scroll-reverser"
    cask "tinycast"

    brew "create-dmg"
    brew "wireguard-tools"

    # cask "jaehong21/tap/daylite" # auto_updates; no greedy
    # cask "openlogi"
    # cask "voiceink"
  '';

  # home.activation.brewBundle = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
  #   "$brew_bin" update
  #   "$brew_bin" bundle install --file="${brewfilePath} --upgrade"
  #   "$brew_bin" bundle cleanup --file="${brewfilePath} --force --all"
  # '';
}
