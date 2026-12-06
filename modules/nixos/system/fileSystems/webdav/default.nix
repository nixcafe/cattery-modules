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

  cfg = config.${namespace}.system.fileSystems.webdav;

  webdavType = types.submodule (
    { name, ... }:
    {
      options = with types; {
        url = mkOption {
          type = str;
          default = "";
          description = "Base URL of the WebDAV server.";
        };
        mounts = mkOption {
          type = attrsOf (mountType name);
          default = { };
          description = "WebDAV mounts, keyed by mount name.";
        };
      };
    }
  );
  mountType =
    davName:
    types.submodule (
      { name, ... }:
      {
        options = with types; {
          path = mkOption {
            type = str;
            default = "";
            description = "Path below the base URL to mount, for example `/documents`.";
          };
          mountPoint = mkOption {
            type = str;
            default = "/mnt/${davName}/${name}";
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
            description = "Idle time before systemd unmounts the WebDAV mount, for example `60s`.";
          };
          extraOptions = mkOption {
            type = listOf str;
            default = [ ];
            description = "Additional davfs2 mount options.";
          };
        };
      }
    );

  toFileSystem =
    _: value:
    (mapAttrs' (
      _: value2:
      nameValuePair value2.mountPoint {
        device = "${value.url}${value2.path}";
        fsType = "davfs";
        options =
          lib.filter (option: option != "") (lib.splitString "," value2.autoMountOpts)
          ++ lib.optional (value2.idleTimeout != null) "x-systemd.idle-timeout=${value2.idleTimeout}"
          ++ value2.extraOptions;
      }
    ) value.mounts);
in
{
  options.${namespace}.system.fileSystems.webdav = with types; {
    enable = lib.mkEnableOption "WebDAV mounts through davfs2";
    client = mkOption {
      type = attrsOf webdavType;
      default = { };
      description = "WebDAV servers to mount from, keyed by name.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.davfs2.enable = true;

    fileSystems = mergeAttrsList (mapAttrsToList toFileSystem cfg.client);
  };
}
