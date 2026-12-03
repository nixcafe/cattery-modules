{
  pkgs,
  lib,
  inputs,
  namespace,
  purr ? { },
  config,
  ...
}:
let
  inherit (lib)
    optionals
    optionalAttrs
    mkDefault
    mkOption
    types
    concatMapAttrs
    intersectLists
    mergeAttrsList
    foldl'
    unique
    ;

  cfg = config.${namespace}.containers;

  # The outer `config` is the host configuration. The submodule below also
  # uses the name `config`, so keep the host value under a distinct name.
  hostStateVersion = config.system.stateVersion;

  servicesEnum = [
    "postgresql"
    "vaultwarden"
    "nginx"
    "acme"
  ];
  sharedServicesEnum = [
    "wg-quick"
    "sing-box"
    "openssh"
  ];

  # Static addresses of containers in the `none` network mode
  generateIps =
    let
      ctrNames = builtins.attrNames cfg;
      ctrIdxs = builtins.genList (i: i) (builtins.length ctrNames);
    in
    foldl' (
      acc: idx:
      acc
      // (
        let
          # idx: 0 1 2 -> ip: 2 3 4
          ip = toString (idx + 2);
        in
        {
          ${builtins.elemAt ctrNames idx} = {
            hostAddress = "172.30.3.1";
            hostAddress6 = "fc00::1";
            localAddress = "172.30.3.${ip}";
            localAddress6 = "fc00::${ip}";
          };
        }
      )
    ) { } ctrIdxs;

  containerType = types.submodule (
    { name, config, ... }:
    {
      options = with types; {
        autoStart = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to start the container at boot.";
        };
        modules = mkOption {
          type = listOf raw;
          default = [ ];
          description = "Extra NixOS modules imported into the container.";
        };
        userName = mkOption {
          type = str;
          default = "root";
          description = "Primary user inside the container.";
        };
        networkMode = mkOption {
          type = enum [
            "host"
            "none"
            "bridge"
          ];
          default = "none";
          description = ''
            Network mode of the container.

            - `host`: share the host network namespace.
            - `none`: use a private veth pair. Addresses are generated unless
              {option}`autoGenerateStaticIp` is disabled.
            - `bridge`: use a private veth pair and attach the host side to
              {option}`hostBridge`.
          '';
        };
        hostBridge = mkOption {
          type = nullOr str;
          default = null;
          example = "br0";
          description = ''
            Bridge the host side of the veth pair is attached to when
            {option}`networkMode` is `bridge`. Conflicts with the host and local
            addresses.
          '';
        };
        forwardPorts = mkOption {
          type = listOf attrs;
          default = [ ];
          example = [
            {
              protocol = "tcp";
              hostPort = 8080;
              containerPort = 80;
            }
          ];
          description = ''
            Ports forwarded from the host to the container, as in
            {option}`containers.<name>.forwardPorts`.
          '';
        };
        hostAddress = mkOption {
          type = nullOr str;
          default = if config.autoGenerateStaticIp then generateIps.${name}.hostAddress else null;
          example = "10.231.136.1";
          description = "IPv4 address of the host side of the veth pair.";
        };
        hostAddress6 = mkOption {
          type = nullOr str;
          default = if config.autoGenerateStaticIp then generateIps.${name}.hostAddress6 else null;
          example = "fc00::1";
          description = "IPv6 address of the host side of the veth pair.";
        };
        localAddress = mkOption {
          type = nullOr str;
          default = if config.autoGenerateStaticIp then generateIps.${name}.localAddress else null;
          example = "10.231.136.2";
          description = "IPv4 address of the container side of the veth pair.";
        };
        localAddress6 = mkOption {
          type = nullOr str;
          default = if config.autoGenerateStaticIp then generateIps.${name}.localAddress6 else null;
          example = "fc00::2";
          description = "IPv6 address of the container side of the veth pair.";
        };
        autoGenerateStaticIp = lib.mkOption {
          type = lib.types.bool;
          default = config.networkMode == "none" && config.hostBridge == null;
          description = "Whether to generate static addresses for the container.";
        };
        bindMounts = mkOption {
          type = attrs;
          default = { };
          example = lib.literalExpression ''
            { "/home" = { hostPath = "/home/alice";
                          isReadOnly = false; };
            }
          '';
          description = "Extra directories bind mounted into the container.";
        };
        dns = mkOption {
          type = nullOr (listOf str);
          default = null;
          example = [
            "1.1.1.1"
            "8.8.8.8"
          ];
          description = ''
            DNS servers inside the container. When set, the container stops
            copying {file}`resolv.conf` from the host, which breaks name
            resolution in private network namespaces.
          '';
        };
        hostModules = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Whether to import the host modules into the container.";
          };
          modules = mkOption {
            type = listOf raw;
            default = [ inputs.self.nixosModules.default ];
            defaultText = lib.literalExpression "[ inputs.cattery-modules.nixosModules.default ]";
            description = ''
              Host modules imported into the container. The containers module is
              disabled inside the container, so containers do not inherit the
              container definitions of the host.
            '';
          };
          # Services enabled automatically inside the container
          autoLoader = {
            services = mkOption {
              type = listOf (enum servicesEnum);
              default = intersectLists [ "${name}" ] servicesEnum;
              description = "Host services enabled automatically in the container.";
            };
            shared.services = mkOption {
              type = listOf (enum sharedServicesEnum);
              default = intersectLists [ "${name}" ] sharedServicesEnum;
              description = "Shared services enabled automatically in the container.";
            };
            bindSecretsEtc = mkOption {
              type = bool;
              default = false;
              description = "Whether to bind mount the decrypted {file}`/etc` secret files of the automatically enabled services.";
            };
          };
        };
        specialArgs = mkOption {
          type = types.attrsOf types.unspecified;
          default = { };
          description = ''
            Extra special arguments passed to the NixOS modules of the container.
          '';
        };
        config = mkOption {
          type = types.deferredModule;
          default = { };
          description = "NixOS configuration of the container.";
        };
        extraOptions = mkOption {
          type = attrs;
          default = { };
          description = "Additional options merged into `containers.<name>`.";
        };
      };
    }
  );
in
{
  options.${namespace}.containers = mkOption {
    type = types.attrsOf containerType;
    default = { };
    description = "NixOS containers managed with `machinectl`, keyed by container name.";
  };

  config = {
    assertions = lib.concatLists (
      lib.mapAttrsToList (
        name: ctr:
        lib.optional
          (
            ctr.hostBridge != null
            && (
              ctr.hostAddress != null
              || ctr.hostAddress6 != null
              || ctr.localAddress != null
              || ctr.localAddress6 != null
            )
          )
          {
            assertion = false;
            message = "containers.${name}: hostBridge cannot be combined with hostAddress/localAddress. Disable autoGenerateStaticIp or remove hostBridge.";
          }
        ++
          lib.optional
            (
              ctr.networkMode == "host"
              && (
                ctr.hostBridge != null
                || ctr.forwardPorts != [ ]
                || ctr.hostAddress != null
                || ctr.hostAddress6 != null
                || ctr.localAddress != null
                || ctr.localAddress6 != null
              )
            )
            {
              assertion = false;
              message = "containers.${name}: networkMode = \"host\" ignores hostBridge, forwardPorts and static addresses. Use networkMode = \"none\" or \"bridge\" for those options.";
            }
        ++ lib.optional (ctr.networkMode == "bridge" && ctr.hostBridge == null) {
          assertion = false;
          message = "containers.${name}: networkMode = \"bridge\" requires hostBridge.";
        }
      ) cfg
    );

    containers = concatMapAttrs (name: ctr: {
      ${name} =
        let
          # Both NixOS and shared modules live under the same service option
          # tree (`cattery.services.<name>`). Keep the historical
          # `shared.services` option name for compatibility, but enable both
          # groups through `cattery.services`.
          autoServices = unique (
            ctr.hostModules.autoLoader.services ++ ctr.hostModules.autoLoader.shared.services
          );

          userAttrs =
            if ctr.hostModules.enable then
              { ${namespace}.user.name = mkDefault ctr.userName; }
            else
              {
                users.users.${ctr.userName} = lib.mkIf (ctr.userName != "root") {
                  isNormalUser = mkDefault true;
                  uid = mkDefault 1000;
                  group = mkDefault "users";
                  home = mkDefault "/home/${ctr.userName}";
                  extraGroups = mkDefault [ "wheel" ];
                };
              };

          autoLoader = optionalAttrs (ctr.hostModules.enable && autoServices != [ ]) {
            ${namespace}.services = mergeAttrsList (
              map (service: {
                ${service}.enable = mkDefault true;
              }) autoServices
            );
          };
        in
        lib.mkMerge [
          {
            inherit (ctr)
              autoStart
              forwardPorts
              hostAddress
              hostAddress6
              localAddress
              localAddress6
              hostBridge
              ;

            privateNetwork = ctr.networkMode != "host";
            bindMounts =
              let
                autoLoaderSecrets =
                  optionalAttrs (ctr.hostModules.enable && ctr.hostModules.autoLoader.bindSecretsEtc)
                    (
                      foldl' (
                        acc: serviceName:
                        let
                          service = lib.attrByPath [ "${namespace}" "services" serviceName ] { } config;
                          secrets = service.secrets or { };
                          etc = secrets.etc or { };
                          files = etc.files or { };
                          enabled = (secrets.enable or false) && (etc.enable or false);
                        in
                        if !enabled then
                          acc
                        else
                          foldl' (
                            fileAcc: filePath:
                            let
                              source = lib.attrByPath [ filePath "source" ] null files;
                            in
                            if source == null then
                              fileAcc
                            else
                              fileAcc
                              // {
                                "/etc/${filePath}" = {
                                  hostPath = source;
                                  isReadOnly = true;
                                };
                              }
                          ) acc (builtins.attrNames files)
                      ) { } autoServices
                    );
              in
              autoLoaderSecrets // ctr.bindMounts // (ctr.extraOptions.bindMounts or { });

            config = lib.mkMerge [
              {
                imports = ctr.modules ++ optionals ctr.hostModules.enable ctr.hostModules.modules;
                disabledModules = optionals ctr.hostModules.enable [ inputs.self.nixosModules.containers ];
                system.stateVersion = mkDefault hostStateVersion;

                # The host owns the block devices. fstrim inside a container has
                # no effect and can fail when discard is unavailable.
                services.fstrim.enable = mkDefault false;
              }
              (optionalAttrs ctr.hostModules.enable {
                home-manager.users.${ctr.userName}.home.stateVersion = mkDefault hostStateVersion;
              })
              (optionalAttrs (ctr.dns != null) {
                # container-config.nix sets this to mkDefault true and the start
                # script copies the host resolv.conf into the container. That is
                # wrong for private network namespaces, where the host resolver
                # may not be reachable. 900 beats mkDefault but still lets users
                # override it in ctr.config.
                networking.useHostResolvConf = lib.mkOverride 900 false;
                networking.nameservers = ctr.dns;
              })
              (optionalAttrs (ctr.networkMode == "none") {
                # The container init script configures eth0 before systemd starts.
                # Keep NetworkManager (enabled by room.container) from replacing
                # those static addresses with its own DHCP configuration.
                networking.networkmanager.unmanaged = [ "eth0" ];
              })
              userAttrs
              autoLoader
              ctr.config
              (ctr.extraOptions.config or { })
            ];

            specialArgs =
              ctr.specialArgs
              // {
                inherit
                  namespace
                  inputs
                  lib
                  purr
                  ;
                system = pkgs.stdenv.hostPlatform.system;
              }
              // (ctr.extraOptions.specialArgs or { });
          }
          (builtins.removeAttrs ctr.extraOptions [
            "config"
            "bindMounts"
            "specialArgs"
          ])
        ];
    }) cfg;
  };
}
