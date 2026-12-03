{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.apps.antigravity-ide;
in
{
  options.${namespace}.apps.antigravity-ide = {
    enable = lib.mkEnableOption "the Antigravity IDE";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      antigravity-ide
    ];

    # Electron userData: ~/.config/Antigravity IDE
    # VS Code-style data folder (extensions): ~/.antigravity-ide
    # Agent data: ~/.gemini/antigravity-ide
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".gemini"
        ".antigravity-ide"
      ];
      xdg.config.directories = [
        "Antigravity IDE"
      ];
    };
  };
}
