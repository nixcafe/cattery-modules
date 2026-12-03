{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.general;
in
{
  options.${namespace}.room.general = {
    enable = lib.mkEnableOption "the general room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.basis = mkDefaultEnabled;

      system.boot.efi = mkDefaultEnabled;
    };
  };
}
