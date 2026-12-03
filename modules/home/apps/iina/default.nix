{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  cfg = config.${namespace}.apps.iina;
in
{
  options.${namespace}.apps.iina = {
    enable = lib.mkEnableOption "the IINA media player";
  };

  config = lib.mkIf (cfg.enable && isDarwin) {
    home.packages = with pkgs; [
      iina # video player, tho i usually use vlc
    ];
  };
}
