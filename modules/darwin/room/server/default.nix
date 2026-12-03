{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.server;
in
{
  options.${namespace}.room.server = {
    enable = lib.mkEnableOption "the headless server room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.basis = mkDefaultEnabled;
      services.openssh = mkDefaultEnabled;
      system.power = {
        enable = mkDefault true;
        restartAfterPowerFailure = mkDefault true;
        restartAfterFreeze = mkDefault true;
        sleep = {
          computer = mkDefault "never";
          harddisk = mkDefault "never";
        };
      };
    };
  };
}
