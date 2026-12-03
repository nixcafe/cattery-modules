{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.system.boot.efi;
in
{
  options.${namespace}.system.boot.efi = with types; {
    enable = lib.mkEnableOption "systemd-boot on EFI systems";
    configurationLimit = mkOption {
      type = int;
      default = 100;
      description = "Maximum number of generations to keep in the systemd-boot menu.";
    };
  };

  config = lib.mkIf cfg.enable {
    boot.loader = {
      systemd-boot = {
        enable = true;
        inherit (cfg) configurationLimit;
        # Disallow editing the kernel command line at boot
        editor = false;
      };
      efi.canTouchEfiVariables = true;
    };
  };

}
