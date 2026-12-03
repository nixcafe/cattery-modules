{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.tailscale;
in
{
  options.${namespace}.services.tailscale = with types; {
    enable = lib.mkEnableOption "Tailscale";
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.tailscale`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.tailscale = lib.mkMerge [
      {
        enable = true;
      }
      cfg.extraOptions
    ];

    ${namespace}.home.extraOptions = {
      home.packages = with pkgs; [
        tailscale
      ];
    };
  };

}
