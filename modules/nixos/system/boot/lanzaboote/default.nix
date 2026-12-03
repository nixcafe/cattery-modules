{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  cfg = config.${namespace}.system.boot.lanzaboote;
in
{
  options.${namespace}.system.boot.lanzaboote = {
    enable = lib.mkEnableOption "Secure Boot with Lanzaboote";
    pkiBundle = lib.mkOption {
      type = lib.types.nullOr lib.types.externalPath;
      description = "PKI bundle containing the db, PK and KEK keys.";
      default = "/var/lib/sbctl";
    };
    extraOptions = lib.mkOption {
      type = lib.types.attrs;
      default = { };
      description = "Additional options merged into `boot.lanzaboote`.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      # For debugging and troubleshooting Secure Boot.
      pkgs.sbctl
    ];

    # Lanzaboote replaces systemd-boot, which generated hardware
    # configurations usually enable.
    boot.loader.systemd-boot.enable = lib.mkForce false;

    boot.lanzaboote = lib.mkMerge [
      {
        inherit (cfg) pkiBundle;

        enable = true;
      }
      cfg.extraOptions
    ];
  };

}
