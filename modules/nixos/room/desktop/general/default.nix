{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.desktop.general;
in
{
  options.${namespace}.room.desktop.general = {
    enable = lib.mkEnableOption "the desktop general room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.desktop.basis = mkDefaultEnabled;

      system.boot.efi = mkDefaultEnabled;
    };
  };
}
