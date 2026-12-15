{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (config.${namespace}.user) settings;
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  cfg = config.${namespace}.cli-apps.tool.codex;
in
{
  options.${namespace}.cli-apps.tool.codex = {
    enable = lib.mkEnableOption "Codex";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
    settings = lib.mkOption {
      type = lib.types.attrs;
      default = settings.codex.settings or { };
      description = ''
        Configuration written to {file}`$CODEX_HOME/config.toml`. See
        <https://developers.openai.com/codex/config-reference>.
      '';
    };
    context = lib.mkOption {
      type = lib.types.nullOr (lib.types.either lib.types.lines lib.types.path);
      default = settings.codex.context or null;
      description = ''
        Global context written to {file}`$CODEX_HOME/AGENTS.md`, as inline text
        or a path to a file.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = lib.optionals isLinux [ pkgs.bubblewrap ];

    programs.codex = {
      enable = true;
      inherit (cfg) settings;
      context = lib.mkIf (cfg.context != null) cfg.context;
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = lib.optionals (!config.home.preferXdgDirectories) [ ".codex" ];
      xdg.config.directories = lib.optionals config.home.preferXdgDirectories [ "codex" ];
    };
  };
}
