{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.dev-kit.cpp;
in
{
  options.${namespace}.cli-apps.dev-kit.cpp = {
    enable = lib.mkEnableOption "C and C++ build tools";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      autoconf
      automake
      cmake
      gcc
    ];
  };

}
