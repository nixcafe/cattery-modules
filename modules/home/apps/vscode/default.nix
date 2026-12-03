{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (config.${namespace}.user) settings;

  cfg = config.${namespace}.apps.vscode;
in
{
  options.${namespace}.apps.vscode = with types; {
    enable = lib.mkEnableOption "Visual Studio Code";
    profiles = mkOption {
      type = attrs;
      default = settings.vscode.profiles or { };
      description = "Profiles assigned to {option}`programs.vscode.profiles`.";
    };
    commandLineArgs = mkOption {
      default = [ ];
      type = listOf str;
      description = "Additional command-line arguments passed to VS Code.";
    };
    defaultEditor = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to set VS Code as {env}`EDITOR`.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `programs.vscode`.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.vscode = lib.mkMerge [
      {
        inherit (cfg) enable profiles;
        package = pkgs.vscode.override {
          commandLineArgs = [
            "--enable-wayland-ime"
            "--ozone-platform=wayland"
          ]
          ++ cfg.commandLineArgs;
        };
      }
      cfg.extraOptions
    ];

    home.sessionVariables = lib.mkIf cfg.defaultEditor {
      EDITOR = "code --new-window --wait";
      VISUAL = "$EDITOR";
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".vscode"
        ".vscode-shared"
      ];
      xdg.config.directories = [
        "Code"
      ];
    };
  };

}
