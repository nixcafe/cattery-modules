{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.dev-kit.lua;
in
{
  options.${namespace}.cli-apps.dev-kit.lua = {
    enable = lib.mkEnableOption "LuaJIT";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      luajit
    ];
  };

}
