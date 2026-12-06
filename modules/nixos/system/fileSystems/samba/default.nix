{
  pkgs,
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

  # Mount shares as the primary user by default.
  inherit (config.${namespace}.user) uid gid;

  cfg = config.${namespace}.system.fileSystems.samba;

  sambaType = types.submodule (
    { name, ... }:
    {
      options = with types; {
        hostUrl = mkOption {
          type = str;
          default = "";
          description = "Hostname or IP address of the Samba server.";
        };
        binds = mkOption {
          type = attrsOf (bindType name);
          default = { };
          description = "Samba shares to mount, keyed by share name.";
        };
      };
    }
  );
  bindType =
    sambaName:
    types.submodule {
      options = with types; {
        uid = mkOption {
          type = int;
          default = uid;
          description = "UID that owns the mounted files.";
        };
        gid = mkOption {
          type = int;
          default = gid;
          description = "GID that owns the mounted files.";
        };
        autoMountOpts = mkOption {
          type = str;
          description = "systemd automount options that keep the mount from hanging when the server is unreachable.";
          default = "x-systemd.automount,noauto,x-systemd.device-timeout=5s,x-systemd.mount-timeout=5s";
        };
        idleTimeout = mkOption {
          type = nullOr str;
          default = null;
          description = "Idle time before systemd unmounts the share, for example `60s`.";
        };
        secretsPath = mkOption {
          type = path;
          default = "/etc/samba/secrets/${sambaName}.conf";
          description = "Credentials file used to mount the share.";
        };
        extraOptions = mkOption {
          type = listOf str;
          default = [ ];
          description = "Additional CIFS mount options.";
        };
      };
    };

  toFileSystem =
    _: value:
    (mapAttrs' (
      name2: value2:
      nameValuePair "/mnt/${name2}" {
        device = "//${value.hostUrl}/${name2}";
        fsType = "cifs";
        options =
          lib.filter (option: option != "") (lib.splitString "," value2.autoMountOpts)
          ++ lib.optional (value2.idleTimeout != null) "x-systemd.idle-timeout=${value2.idleTimeout}"
          ++ [
            "credentials=${value2.secretsPath}"
            "uid=${toString value2.uid}"
            "gid=${toString value2.gid}"
          ]
          ++ value2.extraOptions;
      }
    ) value.binds);
in
{
  options.${namespace}.system.fileSystems.samba = with types; {
    enable = lib.mkEnableOption "CIFS mounts of Samba shares";
    client = mkOption {
      type = attrsOf sambaType;
      default = { };
      description = "Samba servers to mount shares from, keyed by name.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [ cifs-utils ];

    fileSystems = mergeAttrsList (mapAttrsToList toFileSystem cfg.client);
  };
}
