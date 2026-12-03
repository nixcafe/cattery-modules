{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (config.${namespace}.user) settings;
  cfg = config.${namespace}.cli-apps.tool.pi;
in
{
  options.${namespace}.cli-apps.tool.pi = {
    enable = lib.mkEnableOption "the pi coding agent";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
    settings = lib.mkOption {
      type = lib.types.attrs;
      default = settings.pi.settings or { };
      description = ''
        Configuration written to {file}`~/.pi/agent/settings.json`. See
        <https://pi.dev/docs/latest/settings>.
      '';
    };
    models = lib.mkOption {
      type = lib.types.attrs;
      default = settings.pi.models or { };
      description = ''
        Custom model providers written to {file}`~/.pi/agent/models.json`. See
        <https://pi.dev/docs/latest/models>.
      '';
    };
    context = lib.mkOption {
      type = lib.types.nullOr (lib.types.either lib.types.lines lib.types.path);
      default = settings.pi.context or null;
      description = ''
        Global context written to {file}`~/.pi/agent/AGENTS.md`, as inline text
        or a path to a file.
      '';
    };
    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = settings.pi.extraPackages or [ ];
      description = ''
        Extra packages added to the {env}`PATH` of the wrapped binary, such as
        `nodejs` and `bun` for npm packages.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    programs.pi-coding-agent = {
      enable = true;
      inherit (cfg) settings models extraPackages;
      context = lib.mkIf (cfg.context != null) cfg.context;
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".pi"
      ];
    };
  };

}
