{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  cfg = config.${namespace}.cli-apps.android;
in
{
  options.${namespace}.cli-apps.android = {
    enable = lib.mkEnableOption "Android platform tools";
  };

  config = lib.mkIf (cfg.enable && isDarwin) { home.packages = with pkgs; [ android-tools ]; };

}
