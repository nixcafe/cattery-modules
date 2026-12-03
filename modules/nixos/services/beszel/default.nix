{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.beszel;

  envPath =
    let
      files = builtins.attrNames cfg.secrets.etc.files;
    in
    if files != [ ] then "/etc/${builtins.head files}" else null;
in
{
  options.${namespace}.services.beszel = with types; {
    enable = lib.mkEnableOption "Beszel monitoring";
    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to open the Beszel hub port in the firewall.";
    };
    hub = {
      enable = mkOption {
        type = bool;
        default = true;
        description = "Whether to run the Beszel hub. Disable this when the hub runs in Docker.";
      };
      host = mkOption {
        type = str;
        default = "127.0.0.1";
        description = "Address the Beszel hub web interface listens on.";
      };
      port = mkOption {
        type = port;
        default = 8090;
        description = "Port the Beszel hub web interface listens on.";
      };
    };
    agent = {
      enable = mkOption {
        type = bool;
        default = true;
        description = "Whether to run the Beszel agent. Disable this when the agent runs in Docker.";
      };
      environmentFile = mkOption {
        type = nullOr path;
        default = null;
        description = "Environment file of the Beszel agent. Falls back to the secret file when secrets are enabled.";
      };
      smartmon.enable = mkOption {
        type = bool;
        default = true;
        description = "Whether to enable S.M.A.R.T. disk monitoring in the Beszel agent.";
      };
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.beszel`.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.firewall = lib.mkIf (cfg.openFirewall && cfg.hub.enable) {
      allowedTCPPorts = [ cfg.hub.port ];
    };

    services.beszel = lib.mkMerge [
      {
        hub = {
          enable = cfg.hub.enable;
          inherit (cfg.hub) host port;
        };
        agent = {
          enable = cfg.agent.enable;
          smartmon.enable = cfg.agent.smartmon.enable;
          environmentFile =
            if cfg.agent.environmentFile != null then
              cfg.agent.environmentFile
            else if cfg.secrets.enable then
              envPath
            else
              null;
        };
      }
      cfg.extraOptions
    ];
  };
}
