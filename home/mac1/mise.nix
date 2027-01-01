{ lib, ... }:

{
  # programs.mise = {
  #   enable = true;
  #   enableZshIntegration = true;

  #   # Keep the mise binary managed outside Home Manager for now.
  #   # ~/.config/mise/config.toml is linked below to this repository so it can
  #   # be edited directly without re-running Home Manager for content changes.

  #   # NOTE: Do not set `globalConfig` here; that would generate an immutable Nix file.
  # };

  # Manually installed using the recommended method:
  # https://mise.jdx.dev/installing-mise.html#recommended
  # curl -fsSL https://mise.run | sh
  # Activate after other integrations have modified PATH.
  programs.zsh.initContent = lib.mkOrder 2000 ''
    if command -v mise >/dev/null 2>&1; then
      eval "$(mise activate zsh)"
    fi
  '';

  # ~/.config/mise/config.toml is linked per host (mac1, mini1) so each
  # machine keeps its own tool list; see home/<host>/configuration.nix.
}
