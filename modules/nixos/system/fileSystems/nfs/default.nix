{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    mkOption
    types
    nameValuePair
    mergeAttrsList
    mapAttrsToList
    mapAttrs'
    ;

  cfg = config.${namespace}.system.fileSystems.nfs;

  nfsType = types.submodule (_: {
    options = with types; {
      server = mkOption {
        type = str;
        default = "";
        description = "Hostname or IP address of the NFS server.";
      };
      mounts = mkOption {
        type = attrsOf mountType;
        default = { };
        description = "NFS mounts, keyed by mount name.";
      };
    };
  });
  mountType = types.submodule (
    { name, ... }:
    {
      options = with types; {
        export = mkOption {
          type = str;
          default = "";
          description = "Exported path on the NFS server, for example {file}`/export/data`.";
        };
        mountPoint = mkOption {
          type = str;
          default = "/mnt/${name}";
          description = "Local mount point.";
        };
        autoMountOpts = mkOption {
          type = str;
          default = "x-systemd.automount,noauto,x-systemd.device-timeout=5s,x-systemd.mount-timeout=5s";
          description = "systemd automount options that keep the mount from hanging when the server is unreachable.";
        };
        idleTimeout = mkOption {
          type = nullOr str;
          default = null;
          description = "Idle time before systemd unmounts the NFS export, for example `60s`.";
        };
        extraOptions = mkOption {
          type = listOf str;
          default = [ ];
          description = "Additional NFS mount options.";
        };
      };
    }
  );

  toFileSystem =
    _: value:
    (mapAttrs' (
      _: value2:
      nameValuePair value2.mountPoint {
        device = "${value.server}:${value2.export}";
        fsType = "nfs";
        options =
          lib.filter (option: option != "") (lib.splitString "," value2.autoMountOpts)
          ++ lib.optional (value2.idleTimeout != null) "x-systemd.idle-timeout=${value2.idleTimeout}"
          ++ value2.extraOptions;
      }
    ) value.mounts);
in
{
  options.${namespace}.system.fileSystems.nfs = with types; {
    enable = lib.mkEnableOption "NFS mounts";
    client = mkOption {
      type = attrsOf nfsType;
      default = { };
      description = "NFS servers to mount from, keyed by name.";
    };
  };

  config = lib.mkIf cfg.enable {
    boot.supportedFilesystems = [ "nfs" ];

    fileSystems = mergeAttrsList (mapAttrsToList toFileSystem cfg.client);
  };
}
