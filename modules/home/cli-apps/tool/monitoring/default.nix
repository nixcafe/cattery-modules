{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.monitoring;
in
{
  options.${namespace}.cli-apps.tool.monitoring = {
    enable = lib.mkEnableOption "system monitoring tools";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      glances
      inxi
      iftop
    ];

    programs = {
      btop.enable = true;
      htop.enable = true;
    };
  };

}
