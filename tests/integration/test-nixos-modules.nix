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
    assertFalse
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

  serviceSecrets =
    (evalNixos {
      modules = [
        {
          users = {
            groups.config-readers = { };
            users.config-owner = {
              isSystemUser = true;
              group = "config-readers";
            };
          };
          ${namespace} = {
            secrets.enable = true;
            cli-apps.ssh.knownHostsFileNames = [ "known_hosts" ];
            services = {
              acme = {
                enable = true;
                email = "admin@example.org";
                certs = {
                  "example.org" = { };
                  "www.example.org" = { };
                  "example.net".environmentFile = "/run/acme/custom.env";
                };
              };
              nginx = {
                enable = true;
                secrets = {
                  owner = "config-owner";
                  configNames = [ "site.conf" ];
                  etc.useSymlink = false;
                };
              };
              nfs = {
                enable = true;
                useWizard = true;
              };
              samba = {
                enable = true;
                useWizard = true;
              };
              sanoid = {
                enable = true;
                useWizard = true;
              };
              vaultwarden.enable = true;
            };
          };
        }
      ];
    }).config;
  permissionOf =
    name:
    builtins.intersectAttrs {
      owner = null;
      mode = null;
    } serviceSecrets.age.secrets.${name};

  credentialSecrets =
    (evalNixos {
      modules = [
        {
          ${namespace} = {
            secrets.enable = true;
            services = {
              cloudflared = {
                enable = true;
                tunnels.test = { };
              };
              gitea-actions-runner = {
                enable = true;
                url = "https://forge.example.com";
                instances.test = { };
              };
            };
          };
        }
      ];
    }).config.age.secrets;

  showmethekey = evalNixos {
    modules = [ { ${namespace}.apps.showmethekey.enable = true; } ];
  };
  customShowmethekey = evalNixos {
    modules = [
      (
        { pkgs, ... }:
        {
          ${namespace}.apps.showmethekey = {
            enable = true;
            package = pkgs.writeShellScriptBin "custom-showmethekey" "";
          };
          security.polkit.enablePkexecWrapper = false;
        }
      )
    ];
  };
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

  showmethekey = [
    (test "has no failing assertions" (assertEq (failedAssertions showmethekey) [ ]))
    (test "installs showmethekey" (
      assertTrue (
        builtins.elem "showmethekey" (map lib.getName showmethekey.config.environment.systemPackages)
      )
    ))
    (test "enables dconf, polkit and pkexec" (
      assertSubset showmethekey.config {
        programs.dconf.enable = true;
        security = {
          polkit = {
            enable = true;
            enablePkexecWrapper = true;
          };
          wrappers.pkexec.enable = true;
        };
      }
    ))
    (test "links polkit files into the system profile" (
      assertTrue (builtins.elem "/share/polkit-1" showmethekey.config.environment.pathsToLink)
    ))
    (test "allows custom package and pkexec override" (
      assertEq
        {
          customInstalled = builtins.elem "custom-showmethekey" (
            map lib.getName customShowmethekey.config.environment.systemPackages
          );
          defaultInstalled = builtins.elem "showmethekey" (
            map lib.getName customShowmethekey.config.environment.systemPackages
          );
          pkexecWrapper = customShowmethekey.config.security.polkit.enablePkexecWrapper;
        }
        {
          customInstalled = true;
          defaultInstalled = false;
          pkexecWrapper = false;
        }
    ))
    (test "leaves the pkexec wrapper off when disabled" (
      assertFalse customShowmethekey.config.security.wrappers.pkexec.enable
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
        mode = "0400";
      }
    ))
    (test "links the decrypted secret into etc" (
      assertEq nginx.config.environment.etc."nginx/conf.d/site.conf".source "/run/agenix/${nginxSecret}"
    ))
    (test "installs the agenix CLI" (
      assertTrue (builtins.elem "agenix" (map lib.getName nginx.config.environment.systemPackages))
    ))
    (test "resolves the decrypted group from the overridden owner's primary group" (
      assertSubset serviceSecrets.age.secrets.${nginxSecret} {
        owner = "config-owner";
        group = "config-readers";
      }
    ))
    (test "keeps copy mode with the configured owner and native etc group default" (
      assertSubset serviceSecrets.environment.etc."nginx/conf.d/site.conf" {
        user = "config-owner";
        group = "+0";
        mode = "0400";
      }
    ))
    (test "maps only the default ACME environment files" (
      assertEq serviceSecrets.${namespace}.services.acme.secrets.configNames [ "example.org.env" ]
    ))
    (test "uses root-only permissions for environment files and server config" (
      assertEq
        (map permissionOf [
          "shared/global/acme/env/example.org.env"
          "hosts/cattery-nixos/global/vaultwarden/vaultwarden.env"
          "hosts/cattery-nixos/global/nfs/exports"
          "hosts/cattery-nixos/global/samba/smb.conf"
        ])
        (
          lib.replicate 4 {
            owner = "root";
            mode = "0400";
          }
        )
    ))
    (test "keeps Sanoid config and system SSH known_hosts readable" (
      assertEq
        (map permissionOf [
          "hosts/cattery-nixos/global/sanoid/sanoid.conf"
          "shared/global/ssh/known_hosts"
        ])
        (
          lib.replicate 2 {
            owner = "root";
            mode = "0444";
          }
        )
    ))
    (test "owns the cloudflared credentials as root" (
      assertSubset credentialSecrets."shared/global/cloudflared/credentials/test.json" {
        owner = "root";
        group = "root";
      }
    ))
    (test "owns the Gitea Actions runner token file as root" (
      assertSubset credentialSecrets."hosts/cattery-nixos/global/gitea-runner/env/test.env" {
        owner = "root";
        group = "root";
      }
    ))
  ];
}
