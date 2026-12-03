{
  lib,
  config,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (config.${namespace}) user;

  cfg = config.${namespace}.desktop.addons.catppuccin;
in
{
  options.${namespace}.desktop.addons.catppuccin = with types; {
    enable = lib.mkEnableOption "Catppuccin";
    autoEnable = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      description = "Whether to enable all Catppuccin integrations by default.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = user.settings.catppuccin.global or { };
      description = "Additional options merged into `catppuccin`.";
    };
  };

  config = lib.mkIf cfg.enable {
    catppuccin = lib.mkMerge [
      {
        inherit (cfg) autoEnable enable;
      }
      cfg.extraOptions
    ];
  };
}
