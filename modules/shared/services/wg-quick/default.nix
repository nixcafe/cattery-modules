{
  pkgs,
  config,
  lib,
  namespace,
  purr,
  ...
}:
let
  inherit (purr.meta) isLinux isDarwin;
  inherit (lib)
    mkOption
    types
    nameValuePair
    ;

  cfg = config.${namespace}.services.wg-quick;

  wg-pkgs = pkgs.wireguard-tools;
  prefix = "/etc/wireguard";
in
{
  options.${namespace}.services.wg-quick = with types; {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = (builtins.length cfg.configNames) > 0;
      description = "Whether to enable WireGuard interfaces managed by wg-quick.";
    };
    configPrefix = mkOption {
      type = str;
      default = prefix;
      readOnly = true;
      description = "Directory containing the WireGuard configuration files.";
    };
    configNames = mkOption {
      type = listOf str;
      default = [ ];
      description = "Names of the configuration files in {file}`${prefix}`, without the `.conf` suffix.";
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        environment.systemPackages = [ wg-pkgs ];
      }

      (lib.optionalAttrs isDarwin {
        # macOS has no kernel WireGuard, wg-quick runs the userspace wireguard-go.
        environment.systemPackages = [ pkgs.wireguard-go ];

        launchd.daemons = builtins.listToAttrs (
          map (
            name:
            nameValuePair "wg-quick-${name}" {
              # Waits for the Nix store volume before running wg-quick.
              command = "${wg-pkgs}/bin/wg-quick up ${cfg.configPrefix}/${name}.conf";
              # wg-quick on macOS calls route, ifconfig, networksetup and the
              # BSD userland, so the system directories follow the Nix packages.
              path = [
                wg-pkgs
                pkgs.wireguard-go
                "/usr/bin"
                "/bin"
                "/usr/sbin"
                "/sbin"
              ];
              serviceConfig = {
                # Retry until the interface is up, then stay down.
                KeepAlive.SuccessfulExit = false;
                RunAtLoad = true;
                StandardOutPath = "/var/log/wg-quick-${name}.log";
                StandardErrorPath = "/var/log/wg-quick-${name}.log";
              };
            }
          ) cfg.configNames
        );
      })

      (lib.optionalAttrs isLinux {
        networking.wg-quick.interfaces = builtins.listToAttrs (
          map (
            name:
            nameValuePair name {
              configFile = "${cfg.configPrefix}/${name}.conf";
            }
          ) cfg.configNames
        );
      })
    ]
  );
}
