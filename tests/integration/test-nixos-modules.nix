# NixOS feature modules mapped onto their NixOS options.
{
  lib,
  helpers,
  ...
}:
let
  inherit (helpers)
    assertAttrNames
    assertEq
    assertSubset
    assertTrue
    evalNixos
    failedAssertions
    mkSuite
    namespace
    test
    ;

  features = evalNixos {
    modules = [
      {
        ${namespace} = {
          cli-apps.mtr.enable = true;
          services = {
            cron.enable = true;
            docker.enable = true;
            tailscale.enable = true;
            openssh = {
              enable = true;
              settings.PasswordAuthentication = false;
              extraOptions.ports = [ 2222 ];
            };
          };
          system = {
            locale.enable = true;
            time.enable = true;
            ulimit = {
              enable = true;
              openFilesLimit = 4096;
            };
            boot.kernel = {
              version = "6.12";
              useIpForward = true;
              sysctl."vm.swappiness" = 10;
            };
          };
        };
      }
    ];
  };
  cfg = features.config;

  localized = evalNixos {
    modules = [
      {
        ${namespace} = {
          system.locale.enable = true;
          system.time.enable = true;
          user.settings = {
            defaultLocale = "ja_JP.UTF-8";
            timeZone = "Asia/Tokyo";
          };
        };
      }
    ];
  };

  conflictingKernel = evalNixos {
    modules = [
      {
        ${namespace}.system.boot.kernel = {
          version = "6.12";
          useLatestZfsCompatible = true;
        };
      }
    ];
  };

  nginx = evalNixos {
    modules = [
      {
        ${namespace} = {
          secrets.enable = true;
          services.openssh.enable = true;
          services.nginx = {
            enable = true;
            secrets.configNames = [ "site.conf" ];
          };
        };
      }
    ];
  };
  nginxSecret = "hosts/cattery-nixos/global/nginx/conf.d/site.conf";
in
mkSuite {
  evaluation = [
    (test "has no failing assertions" (assertEq (failedAssertions features) [ ]))
    (test "has no warnings" (assertEq cfg.warnings [ ]))
  ];

  openssh = [
    (test "enables sshd with the given settings" (
      assertSubset cfg.services.openssh {
        enable = true;
        settings.PasswordAuthentication = false;
      }
    ))
    (test "applies extraOptions" (assertEq cfg.services.openssh.ports [ 2222 ]))
  ];

  services = [
    (test "enables cron" (assertTrue cfg.services.cron.enable))
    (test "enables mtr" (assertTrue cfg.programs.mtr.enable))
    (test "enables docker on btrfs" (
      assertSubset cfg.virtualisation.docker {
        enable = true;
        storageDriver = "btrfs";
      }
    ))
    (test "enables tailscale" (assertTrue cfg.services.tailscale.enable))
    (test "adds the tailscale CLI to the bridged home" (
      assertTrue (builtins.elem "tailscale" (map lib.getName cfg.home-manager.users.cat.home.packages))
    ))
  ];

  system = [
    (test "defaults the locale" (assertEq cfg.i18n.defaultLocale "en_US.UTF-8"))
    (test "defaults the time zone" (assertEq cfg.time.timeZone "America/New_York"))
    (test "reads locale and time zone from user settings" (
      assertEq
        [ localized.config.i18n.defaultLocale localized.config.time.timeZone ]
        [
          "ja_JP.UTF-8"
          "Asia/Tokyo"
        ]
    ))
    (test "raises the open files limit" (
      assertTrue (lib.hasInfix "ulimit -n 4096" cfg.environment.extraInit)
    ))
  ];

  kernel = [
    (test "pins the requested kernel series" (
      assertTrue (lib.hasPrefix "6.12." cfg.boot.kernelPackages.kernel.version)
    ))
    (test "sets IP forwarding and extra sysctls" (
      assertSubset cfg.boot.kernel.sysctl {
        "net.ipv4.ip_forward" = 1;
        "vm.swappiness" = 10;
      }
    ))
    (test "rejects an explicit version with useLatestZfsCompatible" (
      assertEq (builtins.length (failedAssertions conflictingKernel)) 1
    ))
  ];

  secrets = [
    (test "has no failing assertions" (assertEq (failedAssertions nginx) [ ]))
    (test "collects the app secrets" (
      assertAttrNames nginx.config.${namespace}.secrets.files [ nginxSecret ]
    ))
    (test "hands the secret to agenix" (
      assertSubset nginx.config.age.secrets.${nginxSecret} {
        file = "/home/cat/agenix/${nginxSecret}.age";
        owner = "nginx";
        group = "nginx";
        mode = "0440";
      }
    ))
    (test "links the decrypted secret into etc" (
      assertEq nginx.config.environment.etc."nginx/conf.d/site.conf".source "/run/agenix/${nginxSecret}"
    ))
    (test "installs the agenix CLI" (
      assertTrue (builtins.elem "agenix" (map lib.getName nginx.config.environment.systemPackages))
    ))
  ];
}
