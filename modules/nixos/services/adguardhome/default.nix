{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.adguardhome;

  # Installs the full config from the secret over the declarative settings.
  secretConfigScript = pkgs.writeShellScript "adguardhome-secret-config" ''
    set -eu
    if [ -f "/etc/adguardhome/AdGuardHome.yaml" ]; then
      install -m 600 /etc/adguardhome/AdGuardHome.yaml "$STATE_DIRECTORY/AdGuardHome.yaml"
      chown --reference="$STATE_DIRECTORY" "$STATE_DIRECTORY/AdGuardHome.yaml"
    fi
  '';
in
{
  options.${namespace}.services.adguardhome = with types; {
    enable = lib.mkEnableOption "AdGuard Home";
    package = lib.mkPackageOption pkgs "adguardhome" { };
    openFirewall = mkOption {
      type = bool;
      default = true;
      description = "Whether to open the firewall for the web interface and DNS (port 53).";
    };
    allowDHCP = mkOption {
      type = bool;
      default = cfg.settings.dhcp.enabled or false;
      description = "Whether to allow AdGuard Home to open raw sockets, as required by its DHCP server.";
    };
    mutableSettings = mkOption {
      type = bool;
      default = true;
      description = "Whether changes made in the web interface persist across service restarts.";
    };
    settings = mkOption {
      type = nullOr attrs;
      default = null;
      description = ''
        AdGuard Home configuration. See
        <https://github.com/AdguardTeam/AdGuardHome/wiki/Configuration#configuration-file>
        for the supported values.

        Ignored when {option}`useWizard` is enabled.
      '';
    };
    useWizard = mkOption {
      type = bool;
      default = false;
      description = ''
        Whether to use the AdGuardHome.yaml file from the
        `adguardhome/AdGuardHome.yaml` secret instead of {option}`settings`.
      '';
    };
    extraArgs = mkOption {
      type = listOf str;
      default = [ ];
      description = "Extra command line arguments passed to AdGuard Home.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.adguardhome`.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedUDPPorts = [ 53 ];
      allowedTCPPorts = [ 53 ];
    };
    services.adguardhome = lib.mkMerge [
      {
        enable = true;
        inherit (cfg)
          package
          openFirewall
          allowDHCP
          mutableSettings
          extraArgs
          ;
        # Keep `settings` null in wizard mode so AdGuard Home uses the config
        # file installed from the secret instead of a generated one.
        settings = lib.mkIf (!cfg.useWizard) cfg.settings;
      }
      cfg.extraOptions
    ];

    systemd.services.adguardhome = lib.mkIf (cfg.useWizard && cfg.secrets.enable) {
      serviceConfig.ExecStartPre = lib.mkAfter [
        "+${secretConfigScript}"
      ];
    };
  };
}
