{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.basis;
in
{
  options.${namespace}.room.basis = {
    enable = lib.mkEnableOption "the basis room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      cli-apps = {
        mtr = mkDefaultEnabled;
        nix = {
          nix-ld = mkDefaultEnabled;
        };

        # Shared modules
        openssh = mkDefaultEnabled;
      };

      services = {
        cron = mkDefaultEnabled;
        openssh = mkDefaultEnabled;
      };

      system = {
        locale = mkDefaultEnabled;
        network = mkDefaultEnabled;
        time = mkDefaultEnabled;
        boot.kernel.useLatest = mkDefault true;

        # Shared modules
        ulimit = mkDefaultEnabled;
      };

      # Shared modules
      nix = mkDefaultEnabled;
    };

  };
}
