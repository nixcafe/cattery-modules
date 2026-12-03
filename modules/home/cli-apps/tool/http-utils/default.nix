{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.http-utils;
in
{
  options.${namespace}.cli-apps.tool.http-utils = {
    enable = lib.mkEnableOption "HTTP clients and benchmarking tools";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      wget
      curl
      aria2
      wrk # http benchmarking tool
      oha # http load generator inspired by rakyll/hey with tui animation
    ];
  };

}
