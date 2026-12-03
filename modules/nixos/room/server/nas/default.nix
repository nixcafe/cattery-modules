{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.server.nas;
in
{
  options.${namespace}.room.server.nas = {
    enable = lib.mkEnableOption "the NAS server room";

    samba = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable the Samba server.";
      };
    };
    avahi = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable Avahi mDNS.";
      };
    };
    zfs = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether to enable ZFS. Requires {option}`networking.hostId` to be set.";
      };
    };
    samba-wsdd = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable WS-Discovery for Samba.";
      };
    };
    sanoid = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable ZFS snapshots with sanoid.";
      };
    };
    syncoid = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable ZFS replication with syncoid.";
      };
    };
    beszel = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable Beszel monitoring.";
      };
      hub.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to run the Beszel hub. Disable this when the hub runs in Docker.";
      };
      agent.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to run the Beszel agent. Disable this when the agent runs in Docker.";
      };
    };
    netdata = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether to enable Netdata monitoring. Netdata is heavy and conflicts with Beszel.";
      };
    };
    nfs = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable the NFS server.";
      };
    };
    target = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable the iSCSI target.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.server = mkDefaultEnabled;

      services = {
        samba = lib.mkIf cfg.samba.enable {
          enable = mkDefault true;
          openFirewall = mkDefault true;
        };
        avahi = lib.mkIf cfg.avahi.enable {
          enable = mkDefault true;
          openFirewall = mkDefault true;
        };
        samba-wsdd = lib.mkIf cfg.samba-wsdd.enable {
          enable = mkDefault true;
          openFirewall = mkDefault true;
        };
        sanoid = lib.mkIf cfg.sanoid.enable mkDefaultEnabled;
        syncoid = lib.mkIf cfg.syncoid.enable mkDefaultEnabled;
        beszel = lib.mkIf cfg.beszel.enable {
          enable = mkDefault true;
          openFirewall = mkDefault true;
          hub.enable = mkDefault cfg.beszel.hub.enable;
          agent.enable = mkDefault cfg.beszel.agent.enable;
        };
        netdata = lib.mkIf cfg.netdata.enable mkDefaultEnabled;
        nfs = lib.mkIf cfg.nfs.enable {
          enable = mkDefault true;
          openFirewall = mkDefault true;
        };
        target = lib.mkIf cfg.target.enable {
          enable = mkDefault true;
          openFirewall = mkDefault true;
        };
      };

      system.fileSystems.zfs = lib.mkIf cfg.zfs.enable mkDefaultEnabled;
    };

    # Passwordless sudo for wheel users
    security.sudo.wheelNeedsPassword = false;
  };
}
