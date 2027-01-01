{
  config,
  inputs,
  self,
  ...
}:

{
  imports = [ inputs.sops-nix.homeManagerModules.sops ];

  sops = {
    # self.outPath is the flake absolute path
    defaultSopsFile = "${self.outPath}/secrets/encrypted.yaml";
    defaultSopsFormat = "yaml";
    # DARWIN_USER_TEMP_DIR can be cleaned after login, breaking the symlink.
    defaultSecretsMountPoint = "${config.xdg.stateHome}/sops-nix/secrets.d";
    # Post-quantum hybrid identity (age-keygen -pq); no passphrase.
    age.keyFile = "${config.xdg.configHome}/sops/age/keys-pq.txt";
  };

  sops.secrets = {
    "github/token" = { };

    "openrouter/api_key" = { };
    "minimax/api_key" = { };
    "groq/api_key" = { };
    "fireworks/api_key" = { };
    "vercel/api_key" = { };
    "lambda/api_key" = { };
    "prism/codex/api_key" = { };
    "prism/openai/api_key" = { };
    "prism/anthropic/api_key" = { };

    "linear/api_key" = { };
    "tweek/api_key" = { };
    "umami/api_key" = { };
    "daylite/api_key" = { };
    "daylite/encryption_passphrase" = { };
    "grafana/account_token" = { };
  };

  home.sessionVariables = {
    SOPS_AGE_KEY_FILE = "${config.xdg.configHome}/sops/age/keys-pq.txt";
    # GITHUB_TOKEN = "$(cat ${config.sops.secrets."github/token".path})";
    MISE_GITHUB_TOKEN = "$(cat ${config.sops.secrets."github/token".path})";
    GITHUB_PACKAGES_INSTALL_KEY = "$(cat ${config.sops.secrets."github/token".path})";
    OPENROUTER_API_KEY = "$(cat ${config.sops.secrets."openrouter/api_key".path})";
    MINIMAX_API_KEY = "$(cat ${config.sops.secrets."minimax/api_key".path})";
    GROQ_API_KEY = "$(cat ${config.sops.secrets."groq/api_key".path})";
    FIREWORKS_API_KEY = "$(cat ${config.sops.secrets."fireworks/api_key".path})";
    VERCEL_AI_GATEWAY_API_KEY = "$(cat ${config.sops.secrets."vercel/api_key".path})";
    LAMBDA_API_KEY = "$(cat ${config.sops.secrets."lambda/api_key".path})";
    PRISM_CODEX_API_KEY = "$(cat ${config.sops.secrets."prism/codex/api_key".path})";
    PRISM_OPENAI_API_KEY = "$(cat ${config.sops.secrets."prism/openai/api_key".path})";
    PRISM_ANTHROPIC_API_KEY = "$(cat ${config.sops.secrets."prism/anthropic/api_key".path})";
    LINEAR_API_KEY = "$(cat ${config.sops.secrets."linear/api_key".path})";
    TWEEK_API_KEY = "$(cat ${config.sops.secrets."tweek/api_key".path})";
    UMAMI_API_KEY = "$(cat ${config.sops.secrets."umami/api_key".path})";
    GRAFANA_SERVICE_ACCOUNT_TOKEN = "$(cat ${config.sops.secrets."grafana/account_token".path})";
    DAYLITE_API_KEY = "$(cat ${config.sops.secrets."daylite/api_key".path})";
    DAYLITE_ENCRYPTION_PASSPHRASE = "$(cat ${
      config.sops.secrets."daylite/encryption_passphrase".path
    })";
  };
}
