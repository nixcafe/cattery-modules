{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.system.boot.grub;
in
{
  options.${namespace}.system.boot.grub = with types; {
    enable = lib.mkEnableOption "the GRUB boot loader";
    device = mkOption {
      type = types.str;
      description = "Device GRUB is installed on, or `nodev` on EFI systems.";
      default = "";
      example = "/dev/disk/by-id/wwn-0x500001234567890a";
    };
    configurationLimit = mkOption {
      type = int;
      default = 100;
      description = "Maximum number of generations in the GRUB menu.";
    };
  };

  # Legacy BIOS support
  config = lib.mkIf cfg.enable {
    boot.loader = {
      grub = {
        inherit (cfg) configurationLimit device;

        theme = "${pkgs.nixos-grub2-theme}";
      };
    };
  };
}
