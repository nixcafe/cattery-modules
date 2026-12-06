# Regression tests for module bugs, one group per fixed module.
{
  lib,
  inputs,
  helpers,
  ...
}:
let
  inherit (inputs) self;
  inherit (helpers)
    assertEq
    assertFalse
    assertSubset
    assertTrue
    darwinSystem
    evalDarwin
    evalHome
    evalNixos
    failedAssertions
    mkSuite
    namespace
    test
    ;

  isDrv = lib.hasSuffix ".drv";
  packageNames = packages: map lib.getName packages;
  hasPackage = name: packages: builtins.elem name (packageNames packages);

  nixosWith = settings: (evalNixos { modules = [ { ${namespace} = settings; } ]; }).config;

  hydraWith =
    secrets:
    nixosWith {
      secrets.enable = secrets.enable;
      nix.secrets = secrets;
      services = {
        hydra = {
          enable = true;
          hydraURL = "https://hydra.example.org";
          notificationSender = "hydra@example.org";
        };
        hydra-builder = {
          enable = true;
          queueRunnerAddr = "http://localhost:50051";
        };
      };
    };
  hydra = hydraWith { enable = true; };
  hydraGroups = cfg: unit: cfg.systemd.services.${unit}.serviceConfig.SupplementaryGroups or [ ];

  minimalNixSecrets =
    (evalNixos {
      bundle = [
        self.nixosModules.nix
        self.nixosModules.secrets
        inputs.agenix.nixosModules.default
      ];
      modules = [
        {
          ${namespace} = {
            nix.secrets.enable = true;
            secrets = {
              enable = true;
              secretsPath = "/keys";
            };
          };
        }
      ];
    }).config;

  singBoxWith =
    settings:
    nixosWith {
      secrets.enable = true;
      services.sing-box = {
        inherit settings;
        enable = true;
      };
    };
  singBoxSecretOnly = singBoxWith { };
  singBoxWithSettings = singBoxWith { log.level = "info"; };
  singBoxUnit = cfg: cfg.systemd.services.sing-box.serviceConfig;

  adguard = nixosWith {
    secrets.enable = true;
    services.adguardhome = {
      enable = true;
      useWizard = true;
    };
  };

  homeWith =
    args: modules:
    evalHome (
      args
      // {
        inherit modules;
      }
    );

  # yubikey
  touchDetector = nixosWith {
    apps.yubikey = {
      enable = true;
      touch-detector.enable = true;
    };
  };
  agentOnly = nixosWith {
    apps.yubikey = {
      enable = true;
      agent.enable = true;
    };
  };

  # avahi
  avahi = nixosWith { services.avahi.enable = true; };
  avahiHidden = nixosWith {
    services.avahi = {
      enable = true;
      publish.enable = false;
    };
  };

  networkMounts =
    (nixosWith {
      system.fileSystems = {
        samba = {
          enable = true;
          client.server = {
            hostUrl = "samba.example.com";
            binds = {
              samba-default = { };
              samba-idle.idleTimeout = "2min";
              samba-manual = {
                autoMountOpts = "";
                extraOptions = [ "ro" ];
              };
            };
          };
        };
        nfs = {
          enable = true;
          client.server = {
            server = "nfs.example.com";
            mounts = {
              nfs-default.export = "/export/data";
              nfs-idle = {
                export = "/export/data";
                idleTimeout = "2min";
              };
              nfs-manual = {
                export = "/export/data";
                autoMountOpts = "";
                extraOptions = [ "ro" ];
              };
            };
          };
        };
        webdav = {
          enable = true;
          client.webdav = {
            url = "https://dav.example.com";
            mounts = {
              default.path = "/data";
              idle = {
                path = "/data";
                idleTimeout = "2min";
              };
              manual = {
                path = "/data";
                autoMountOpts = "";
                extraOptions = [ "ro" ];
              };
            };
          };
        };
      };
    }).fileSystems;

  automountOptions = [
    "x-systemd.automount"
    "noauto"
    "x-systemd.device-timeout=5s"
    "x-systemd.mount-timeout=5s"
  ];
  mountOptionTests = mountPrefix: requiredOptions: [
    (test "defaults to individual automount options without an idle timeout" (
      assertEq networkMounts."${mountPrefix}default".options (automountOptions ++ requiredOptions)
    ))
    (test "adds an explicit idle timeout" (
      assertEq networkMounts."${mountPrefix}idle".options (
        automountOptions ++ [ "x-systemd.idle-timeout=2min" ] ++ requiredOptions
      )
    ))
    (test "clears automount options with an empty string" (
      assertEq networkMounts."${mountPrefix}manual".options (requiredOptions ++ [ "ro" ])
    ))
  ];

  # Shared system fonts and the NixOS catppuccin addon.
  latte = {
    user.settings.catppuccin.global.flavor = "latte";
  };
  plainNixos = nixosWith latte;
  fontsNixos = nixosWith { system.fonts.enable = true; };
  catppuccinNixos = nixosWith (latte // { desktop.addons.catppuccin.enable = true; });

  # Containers import the host bundle without the containers module.
  containerHost = nixosWith {
    containers.box = { };
    containers.bare.hostModules.enable = false;
  };
  box = containerHost.containers.box.config;
  bare = containerHost.containers.bare.config;

  # The merged home module on hosts with and without Home Manager.
  homeOverride = evalNixos {
    modules = [
      {
        home-manager.useGlobalPkgs = false;
        ${namespace}.home.extraOptions.xdg.enable = true;
      }
    ];
  };
  noHomeManager = evalNixos {
    bundle = [
      inputs.agenix.nixosModules.default
      self.nixosModules.home
      self.nixosModules.secrets
      self.nixosModules.user
    ];
    modules = [ { ${namespace}.home.extraOptions.xdg.enable = true; } ];
  };
  noHomeManagerDarwin = evalDarwin {
    bundle = [
      inputs.agenix.darwinModules.default
      self.darwinModules.home
      self.darwinModules.secrets
      self.darwinModules.user
    ];
    modules = [ { ${namespace}.home.extraOptions.xdg.enable = true; } ];
  };

  # Root secrets without the `system` and `purr` module arguments.
  standaloneSecrets = evalNixos {
    withPurr = false;
    bundle = [
      inputs.agenix.nixosModules.default
      self.nixosModules.secrets
    ];
    modules = [
      {
        ${namespace}.secrets = {
          enable = true;
          secretsPath = "/secrets";
          hosts.global.files.token = { };
        };
      }
    ];
  };
  standaloneHomeSecrets = homeWith { withPurr = false; } [
    {
      ${namespace}.secrets = {
        enable = true;
        shared.global.files.token = { };
      };
    }
  ];

  # nix-darwin
  noShell = evalDarwin { };
  darwinSsh =
    enable: (evalDarwin { modules = [ { ${namespace}.services.openssh.enable = enable; } ]; }).config;

  # jujutsu
  signKey = {
    ${namespace}.user.settings.gpg.signKey = "0xCAFE";
  };
  jj =
    modules: homeWith { } ([ { ${namespace}.cli-apps.dev-kit.jujutsu.enable = true; } ] ++ modules);
  jjSigned = jj [ signKey ];
  jjKeep = jj [
    signKey
    { ${namespace}.cli-apps.dev-kit.jujutsu.signing.behavior = "keep"; }
  ];
  jjUnsigned = jj [ ];
  jjToml = home: builtins.readFile home.config.xdg.configFile."jj/config.toml".source;

  # home fonts
  homeFonts = homeWith { } [ { ${namespace}.system.fonts.enable = true; } ];
  userFontconfig = homeWith { } [ { fonts.fontconfig.enable = true; } ];
  cacheDirs = home: home.config.${namespace}.system.impermanence.xdg.cache.directories;

  # Platform guards of the flattened home modules.
  apps =
    system: names:
    homeWith { inherit system; } [
      {
        ${namespace}.apps = lib.genAttrs names (_: {
          enable = true;
        });
      }
    ];
  linuxApps = apps "x86_64-linux" [
    "foot"
    "instant-messengers"
    "jetbrains"
  ];
  darwinApps = apps darwinSystem [
    "foot"
    "instant-messengers"
    "jetbrains"
  ];

  # home rooms
  serverMini = homeWith { } [ { ${namespace}.room.server-mini.enable = true; } ];
  devRoom = homeWith { } [ { ${namespace}.room.desktop.dev.enable = true; } ];

  # home catppuccin
  homeLatte = {
    ${namespace}.user.settings.catppuccin.home.flavor = "latte";
  };
  plainHome = homeWith { } [ homeLatte ];
  catppuccinHome = homeWith { } [
    homeLatte
    { ${namespace}.desktop.addons.catppuccin.enable = true; }
  ];
in
mkSuite {
  nixSecrets = [
    (test "evaluates a host without the cattery user module" (
      assertSubset minimalNixSecrets {
        age.secrets."hosts/cattery-nixos/global/nix/encrypted.conf".group = "nix-secrets";
        users.groups.nix-secrets.members = [ ];
      }
    ))
    (test "restricts the Linux Nix include and grants the primary user access" (
      assertSubset hydra {
        age.secrets."hosts/cattery-nixos/global/nix/encrypted.conf" = {
          owner = "root";
          group = "nix-secrets";
          mode = "0440";
        };
        users.groups.nix-secrets.members = [ "cat" ];
      }
    ))
    (test "grants the Nix include group to Hydra units" (
      assertEq (map (hydraGroups hydra) [
        "hydra-evaluator"
        "hydra-queue-runner"
        "hydra-server"
        "hydra-builder"
      ]) (lib.replicate 4 [ "nix-secrets" ])
    ))
    (test "adds the configured group to Hydra units" (
      assertEq (hydraGroups (hydraWith {
        enable = true;
        group = "hydra";
      }) "hydra-builder") [ "hydra" ]
    ))
    (test "skips supplementary groups when Nix secrets are disabled or the group is null or wheel" (
      assertEq
        (map (cfg: hydraGroups cfg "hydra-evaluator") [
          (hydraWith { enable = false; })
          (hydraWith {
            enable = true;
            group = null;
          })
          (hydraWith {
            enable = true;
            group = "wheel";
          })
        ])
        [
          [ ]
          [ ]
          [ ]
        ]
    ))
  ];

  secretConfigScripts = [
    (test "runs the AdGuard Home wizard copy as root under a dynamic service user" (
      assertTrue (
        adguard.systemd.services.adguardhome.serviceConfig.DynamicUser
        && lib.any (
          command: lib.hasPrefix "+" command && lib.hasSuffix "-adguardhome-secret-config" command
        ) adguard.systemd.services.adguardhome.serviceConfig.ExecStartPre
        && adguard.age.secrets."hosts/cattery-nixos/global/adguardhome/AdGuardHome.yaml".mode == "0400"
      )
    ))
    (test "uses the staged config with a /etc fallback when sing-box settings are empty" (
      assertTrue (
        lib.hasSuffix "-sing-box-start" (lib.last (singBoxUnit singBoxSecretOnly).ExecStart)
        && lib.hasSuffix "-sing-box-secret-config" (lib.last (singBoxUnit singBoxSecretOnly).ExecStartPre)
      )
    ))
    (test "uses upstream runtime directory for declarative sing-box settings" (
      assertTrue (
        lib.hasInfix "\${RUNTIME_DIRECTORY}" (lib.last (singBoxUnit singBoxWithSettings).ExecStart)
      )
    ))
    (test "refreshes the secret-only sing-box config before signalling reload" (
      assertTrue (
        lib.hasSuffix "-sing-box-secret-config" (
          builtins.elemAt (singBoxUnit singBoxSecretOnly).ExecReload 1
        )
        && lib.hasSuffix "/bin/kill -HUP $MAINPID" (lib.last (singBoxUnit singBoxSecretOnly).ExecReload)
      )
    ))
    (test "runs the sing-box pre-start hooks in generation then secret order" (
      assertEq
        (map (command: [
          (lib.hasPrefix "+" command)
          (lib.hasSuffix "-sing-box-secret-config" command)
        ]) (singBoxUnit singBoxWithSettings).ExecStartPre)
        [
          [
            true
            false
          ]
          [
            true
            true
          ]
        ]
    ))
  ];

  yubikey = [
    (test "touch-detector.enable enables the touch detector" (
      assertTrue touchDetector.programs.yubikey-touch-detector.enable
    ))
    (test "the touch detector does not follow agent.enable" (
      assertSubset agentOnly {
        services.yubikey-agent.enable = true;
        programs.yubikey-touch-detector.enable = false;
      }
    ))
  ];

  avahi = [
    (test "publishes without the obsolete publish.enable warning" (assertEq avahi.warnings [ ]))
    (test "publishes by default" (
      assertSubset avahi.services.avahi {
        publish.enable = null;
        settings.publish.disable-publishing = false;
      }
    ))
    (test "publish.enable = false disables publishing" (
      assertTrue avahiHidden.services.avahi.settings.publish.disable-publishing
    ))
  ];

  samba = mountOptionTests "/mnt/samba-" [
    "credentials=/etc/samba/secrets/server.conf"
    "uid=1000"
    "gid=100"
  ];
  nfs = mountOptionTests "/mnt/nfs-" [ ];
  webdav = mountOptionTests "/mnt/webdav/" [ ];

  fonts = [
    (test "leaves fontDir alone when disabled" (assertFalse plainNixos.fonts.fontDir.enable))
    (test "enables fontDir on Linux when enabled" (assertTrue fontsNixos.fonts.fontDir.enable))
  ];

  catppuccin = [
    (test "NixOS addon leaves catppuccin alone when disabled" (
      assertFalse (plainNixos.catppuccin.enable || plainNixos.catppuccin.flavor == "latte")
    ))
    (test "NixOS addon applies user settings when enabled" (
      assertSubset catppuccinNixos.catppuccin {
        enable = true;
        autoEnable = true;
        flavor = "latte";
      }
    ))
    (test "home addon leaves catppuccin alone when disabled" (
      assertFalse (plainHome.config.catppuccin.enable || plainHome.config.catppuccin.flavor == "latte")
    ))
    (test "home addon applies user settings when enabled" (
      assertSubset catppuccinHome.config.catppuccin {
        enable = true;
        flavor = "latte";
      }
    ))
  ];

  containers = [
    (test "host has no failing assertions" (assertEq containerHost.warnings [ ]))
    (test "imports the cattery bundle" (assertEq box.${namespace}.user.name "root"))
    (test "imports the third-party modules of the bundle" (
      assertTrue (box ? age && box ? home-manager)
    ))
    (test "disables the containers module inside the container" (
      assertFalse (box.${namespace} ? containers)
    ))
    (test "skips host modules when disabled" (assertFalse (bare ? ${namespace})))
    (test "follows the host state version" (
      assertEq box.system.stateVersion containerHost.system.stateVersion
    ))
  ];

  home = [
    (test "forwards extraOptions and keeps them readable" (
      assertEq
        [
          homeOverride.config.home-manager.users.cat.xdg.enable
          homeOverride.config.${namespace}.home.extraOptions.xdg.enable
        ]
        [
          true
          true
        ]
    ))
    (test "lets hosts override the Home Manager defaults" (
      assertSubset homeOverride.config.home-manager {
        useGlobalPkgs = false;
        useUserPackages = true;
      }
    ))
    (test "evaluates on NixOS without Home Manager" (
      assertEq noHomeManager.config.${namespace}.home.extraOptions.xdg.enable true
    ))
    (test "evaluates on nix-darwin without Home Manager" (
      assertEq noHomeManagerDarwin.config.${namespace}.home.extraOptions.xdg.enable true
    ))
  ];

  secrets = [
    (test "NixOS secrets evaluate without system and purr" (
      assertSubset standaloneSecrets.config.age.secrets."hosts/localhost/global/token" {
        file = "/secrets/hosts/localhost/global/token.age";
        owner = "root";
      }
    ))
    (test "NixOS secrets install agenix for the host platform" (
      assertTrue (hasPackage "agenix" standaloneSecrets.config.environment.systemPackages)
    ))
    (test "home secrets evaluate without system and purr" (
      assertSubset standaloneHomeSecrets.config.age.secrets."shared/global/token" {
        file = "/home/cat/agenix/shared/global/token.age";
      }
    ))
    (test "home secrets install agenix for the host platform" (
      assertTrue (hasPackage "agenix" standaloneHomeSecrets.config.home.packages)
    ))
    (test "the yubikey option is gone" (
      assertFalse (standaloneSecrets.options.${namespace}.secrets ? yubikey)
    ))
  ];

  darwin = [
    (test "evaluates without a login shell" (assertEq (failedAssertions noShell) [ ]))
    (test "adds no null login shell" (
      assertFalse (builtins.elem null noShell.config.environment.shells)
    ))
    (test "instantiates without a login shell" (assertTrue (isDrv noShell.system.drvPath)))
    (test "openssh leaves sshd alone when disabled" (
      assertEq (darwinSsh false).services.openssh.enable null
    ))
    (test "openssh enables sshd when enabled" (assertTrue (darwinSsh true).services.openssh.enable))
  ];

  jujutsu = [
    (test "signs on push with the own behavior" (
      assertTrue jjSigned.config.programs.jujutsu.settings.git.sign-on-push
    ))
    (test "writes a boolean sign-on-push" (
      assertTrue (lib.hasInfix "sign-on-push = true" (jjToml jjSigned))
    ))
    (test "omits sign-on-push for other behaviors" (
      assertFalse (jjKeep.config.programs.jujutsu.settings.git ? sign-on-push)
    ))
    (test "omits sign-on-push without signing" (
      assertFalse (lib.hasInfix "sign-on-push" (jjToml jjUnsigned))
    ))
    (test "has no persistence option" (
      assertFalse (jjUnsigned.options.${namespace}.cli-apps.dev-kit.jujutsu ? persistence)
    ))
  ];

  installer = [
    (test "has no persistence option" (
      assertFalse (jjUnsigned.options.${namespace}.cli-apps.tool.installer ? persistence)
    ))
  ];

  homeFonts = [
    (test "persists nothing when disabled" (
      assertFalse (builtins.elem "fontconfig" (cacheDirs jjUnsigned))
    ))
    (test "lets users enable fontconfig themselves" (
      assertTrue userFontconfig.config.fonts.fontconfig.enable
    ))
    (test "enables fontconfig when enabled" (assertTrue homeFonts.config.fonts.fontconfig.enable))
    (test "persists the fontconfig cache when enabled" (
      assertTrue (builtins.elem "fontconfig" (cacheDirs homeFonts))
    ))
  ];

  platformGuards = [
    (test "Linux homes get foot and the Linux-only apps" (
      assertEq
        [
          linuxApps.config.programs.foot.enable
          (hasPackage "signal-desktop" linuxApps.config.home.packages)
          (hasPackage "jetbrains-toolbox" linuxApps.config.home.packages)
        ]
        [
          true
          true
          true
        ]
    ))
    (test "macOS homes skip foot and the Linux-only apps" (
      assertEq
        [
          darwinApps.config.programs.foot.enable
          (hasPackage "signal-desktop" darwinApps.config.home.packages)
          (hasPackage "jetbrains-toolbox" darwinApps.config.home.packages)
        ]
        [
          false
          false
          false
        ]
    ))
    (test "both platforms get the shared apps" (
      assertEq
        (map
          (
            home:
            hasPackage "telegram-desktop" home.config.home.packages
            && hasPackage "clion" home.config.home.packages
          )
          [
            linuxApps
            darwinApps
          ]
        )
        [
          true
          true
        ]
    ))
    (test "macOS apps evaluate cleanly" (assertEq (failedAssertions darwinApps) [ ]))
  ];

  rooms = [
    (test "awww has its own enable description" (
      assertEq jjUnsigned.options.${namespace}.services.awww.enable.description
        "Whether to enable the awww wallpaper daemon."
    ))
    (test "server-mini enables its own defaults" (
      assertSubset serverMini.config.${namespace} {
        room.basis.enable = true;
        cli-apps.shell.starship.enable = true;
        room.server.enable = false;
      }
    ))
    (test "desktop.dev no longer enables JetBrains" (
      assertFalse devRoom.config.${namespace}.apps.jetbrains.enable
    ))
  ];
}
