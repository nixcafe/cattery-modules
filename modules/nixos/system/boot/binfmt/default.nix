{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.boot.binfmt;
in
{
  options.${namespace}.system.boot.binfmt = {
    enable = lib.mkEnableOption "aarch64-linux emulation through binfmt";
  };

  config = lib.mkIf cfg.enable {
    boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
  };

}
