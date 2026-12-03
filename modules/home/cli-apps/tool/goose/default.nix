{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.goose;
in
{
  options.${namespace}.cli-apps.tool.goose = {
    enable = lib.mkEnableOption "the Goose CLI";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      goose-cli
    ];

    # Goose keeps config and secrets under ~/.config/goose and the session SQLite
    # database under ~/.local/share/goose.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.config.directories = [
        "goose"
      ];
      xdg.data.directories = [
        "goose"
      ];
    };
  };
}
