{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.installer;
in
{
  options.${namespace}.cli-apps.tool.installer = {
    enable = lib.mkEnableOption "NixOS installation and deployment tools";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      disko
      colmena
      nixos-anywhere
      deploy-rs
    ];
  };

}
