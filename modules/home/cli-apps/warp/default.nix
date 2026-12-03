{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.cli-apps.warp;
in
{
  options.${namespace}.cli-apps.warp = {
    enable = lib.mkEnableOption "Cloudflare WARP";
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    home.packages = with pkgs; [
      cloudflare-warp
    ];
  };

}
