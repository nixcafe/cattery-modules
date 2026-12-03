{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    mkPackageOption
    optionals
    types
    ;

  cfg = config.${namespace}.services.k3s;
in
{
  options.${namespace}.services.k3s = with types; {
    enable = mkEnableOption "K3s";
    package = mkPackageOption pkgs "k3s" { };
    role = mkOption {
      type = enum [
        "server"
        "agent"
      ];
      default = "server";
      description = "Role of this K3s node.";
    };
    serverAddr = mkOption {
      type = str;
      default = "";
      example = "https://10.0.0.10:6443";
      description = "Address of the K3s server that agents and additional servers join.";
    };
    tokenFile = mkOption {
      type = nullOr path;
      default = null;
      description = "File containing the K3s server token.";
    };
    agentTokenFile = mkOption {
      type = nullOr path;
      default = null;
      description = "File containing the K3s agent token. Only used on server nodes.";
    };
    clusterInit = mkOption {
      type = bool;
      default = false;
      description = "Whether to initialize a new cluster with embedded etcd.";
    };
    disableAgent = mkOption {
      type = bool;
      default = false;
      description = "Whether to run the server without the local agent.";
    };
    disable = mkOption {
      type = listOf str;
      default = [ ];
      example = [
        "traefik"
        "servicelb"
      ];
      description = "Packaged K3s components to disable.";
    };
    extraFlags = mkOption {
      type = listOf str;
      default = [ ];
      description = "Additional flags passed to K3s.";
    };
    configPath = mkOption {
      type = nullOr path;
      default = null;
      description = "Path to a K3s YAML configuration file.";
    };
    nodeName = mkOption {
      type = nullOr str;
      default = null;
      description = "K3s node name.";
    };
    nodeIP = mkOption {
      type = nullOr str;
      default = null;
      description = "IP address advertised for this K3s node.";
    };
    manifests = mkOption {
      type = attrs;
      default = { };
      description = "Auto-deployed manifests assigned to {option}`services.k3s.manifests`.";
    };
    autoDeployCharts = mkOption {
      type = attrs;
      default = { };
      description = "Auto-deployed Helm charts assigned to {option}`services.k3s.autoDeployCharts`.";
    };
    charts = mkOption {
      type = attrs;
      default = { };
      description = "Local Helm charts assigned to {option}`services.k3s.charts`.";
    };
    extraPackages = mkOption {
      type = listOf package;
      default = with pkgs; [
        kubectl
        kubernetes-helm
      ];
      description = "Kubernetes command line tools installed on the host.";
    };
    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to open the K3s ports in the firewall.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.k3s`.";
    };
  };

  config = mkIf cfg.enable {
    services.k3s = lib.mkMerge [
      {
        enable = true;
        inherit (cfg)
          package
          role
          serverAddr
          tokenFile
          agentTokenFile
          clusterInit
          disableAgent
          disable
          extraFlags
          configPath
          nodeName
          nodeIP
          manifests
          autoDeployCharts
          charts
          ;
      }
      cfg.extraOptions
    ];

    environment.systemPackages = cfg.extraPackages;

    networking.firewall = mkIf cfg.openFirewall {
      allowedTCPPorts = [
        10250
      ]
      ++ optionals (cfg.role == "server") [
        6443
        2379
        2380
      ];
      allowedUDPPorts = [ 8472 ];
    };
  };
}
