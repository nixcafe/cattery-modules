{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types optionalAttrs;

  cfg = config.${namespace}.services.nfs;
in
{
  options.${namespace}.services.nfs = with types; {
    enable = lib.mkEnableOption "the NFS server";
    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to open the NFS ports (2049 and 111) in the firewall.";
    };
    useWizard = mkOption {
      type = bool;
      default = false;
      description = "Whether to use {option}`configFile.settingsPath` instead of {option}`exports`.";
    };
    configFile = {
      settingsPath = mkOption {
        type = path;
        default = "/etc/exports";
        description = "Path to the NFS exports file.";
      };
    };
    exports = mkOption {
      type = attrs;
      default = { };
      example = lib.literalExpression ''
        {
          "/export" = {
            "192.168.1.0/24" = [
              "rw"
              "sync"
              "no_subtree_check"
            ];
          };
        }
      '';
      description = ''
        NFS exports assigned to {option}`services.nfs.server.exports`.
        Ignored when {option}`useWizard` is enabled.
      '';
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.nfs.server`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.nfs.server = lib.mkMerge [
      (
        {
          enable = true;
        }
        // optionalAttrs (!cfg.useWizard) {
          inherit (cfg) exports;
        }
      )
      cfg.extraOptions
    ];

    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedTCPPorts = [
        2049
        111
      ];
      allowedUDPPorts = [
        2049
        111
      ];
    };
  };
}
