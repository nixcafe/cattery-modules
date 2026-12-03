{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    elem
    mkEnableOption
    mkIf
    mkOption
    mkPackageOption
    optionals
    types
    ;

  cfg = config.${namespace}.services.kubernetes;
in
{
  options.${namespace}.services.kubernetes = with types; {
    enable = mkEnableOption "upstream Kubernetes";
    package = mkPackageOption pkgs "kubernetes" { };
    roles = mkOption {
      type = listOf (enum [
        "master"
        "node"
      ]);
      default = [
        "master"
        "node"
      ];
      description = ''
        Kubernetes roles of this host. A single node cluster uses both
        `master` and `node`, a control plane host uses `master` and a worker
        uses `node`.
      '';
    };
    masterAddress = mkOption {
      type = str;
      default = "127.0.0.1";
      description = "Cluster-wide address of the Kubernetes master.";
    };
    apiserverAddress = mkOption {
      type = str;
      default = "https://127.0.0.1:6443";
      description = "Cluster-wide URL of the Kubernetes API server.";
    };
    clusterCidr = mkOption {
      type = nullOr str;
      default = "10.1.0.0/16";
      description = "CIDR range used for pods in the cluster.";
    };
    easyCerts = mkOption {
      type = bool;
      default = true;
      description = "Whether to generate the x509 certificates of the cluster automatically.";
    };
    dataDir = mkOption {
      type = path;
      default = "/var/lib/kubernetes";
      description = "Kubernetes state directory.";
    };
    featureGates = mkOption {
      type = attrsOf bool;
      default = { };
      description = "Kubernetes feature gates.";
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
      description = "Whether to open the Kubernetes ports in the firewall.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.kubernetes`.";
    };
  };

  config = mkIf cfg.enable {
    services.kubernetes = lib.mkMerge [
      {
        inherit (cfg)
          package
          roles
          masterAddress
          apiserverAddress
          clusterCidr
          easyCerts
          dataDir
          featureGates
          ;
      }
      cfg.extraOptions
    ];

    environment.systemPackages = cfg.extraPackages;

    networking.firewall = mkIf cfg.openFirewall {
      allowedTCPPorts = [
        10250
      ]
      ++ optionals (elem "master" cfg.roles) [
        6443
        2379
        2380
        10251
        10252
      ];
      allowedUDPPorts = optionals (elem "node" cfg.roles) [ 8472 ];
    };
  };
}
