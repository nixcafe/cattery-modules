{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.vscode-server;
in
{
  options.${namespace}.services.vscode-server = with types; {
    enable = lib.mkEnableOption "the VS Code server";
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.vscode-server`.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.vscode-server = lib.mkMerge [
      {
        enable = true;
      }
      cfg.extraOptions
    ];

    ${namespace}.home.extraOptions = {
      ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
        directories = [
          ".vscode-server"
        ];
      };
    };
  };

}
