# nix-darwin hosts (aarch64-darwin), evaluated from any platform.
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
    failedAssertions
    linuxSystem
    mkSuite
    namespace
    test
    thirdPartyModules
    ;

  # A login shell, which the shared user module adds to `environment.shells`.
  withShell = {
    ${namespace}.user.settings.defaultUserShell = "zsh";
  };

  plain = evalDarwin { modules = [ withShell ]; };

  secretHost =
    (evalDarwin {
      modules = [
        {
          ${namespace} = {
            nix.secrets.enable = true;
            secrets = {
              enable = true;
              hosts.global.files.token = { };
            };
          };
        }
      ];
    }).config;

  basis = evalDarwin {
    modules = [ { ${namespace}.room.basis.enable = true; } ];
  };
  bs = basis.config;

  desktopBasis = evalDarwin {
    modules = [ { ${namespace}.room.desktop.basis.enable = true; } ];
  };
  desk = desktopBasis.config;

  dev = evalDarwin {
    modules = [
      withShell
      {
        ${namespace} = {
          room.desktop.dev.enable = true;
          brew.casks = [ "iina" ];
          services.openssh.enable = true;
          home.extraOptions.home.sessionVariables.CATTERY = "1";
        };
      }
    ];
  };
  cfg = dev.config;

  root = evalDarwin {
    user = "root";
    modules = [ withShell ];
  };

  # Headless Mac mini with the VPN services.
  server = evalDarwin {
    modules = [
      {
        ${namespace} = {
          room.server.enable = true;
          services = {
            wg-quick.configNames = [ "wg0" ];
            sing-box = {
              enable = true;
              settings.log.level = "info";
            };
          };
        };
      }
    ];
  };
  srv = server.config;
  srvPkgs = server._module.args.pkgs;
  wg = srv.launchd.daemons.wg-quick-wg0.serviceConfig;
  wgPlist = srv.environment.launchDaemons."org.nixos.wg-quick-wg0.plist".text;
  singBox = srv.launchd.daemons.sing-box.serviceConfig;
  packageNames = map lib.getName srv.environment.systemPackages;

  displayOnly =
    (evalDarwin {
      modules = [
        {
          ${namespace} = {
            room.server.enable = true;
            system.power.keepAwake.enable = false;
          };
        }
      ];
    }).config;

  awake =
    (evalDarwin {
      modules = [
        {
          ${namespace}.system.power = {
            enable = true;
            keepAwake = {
              enable = true;
              flags = [ "-i" ];
            };
          };
        }
      ];
    }).config;

  url = "https://github.com/nixcafe/cattery-modules";
  localRunner =
    (evalDarwin {
      modules = [
        {
          ${namespace}.services.github-runners = {
            enable = true;
            instances = {
              local = {
                inherit url;
                tokenFile = "/run/secrets/local.token";
              };
              skipped.enable = false;
            };
          };
        }
      ];
    }).config;
  external = evalDarwin {
    modules = [
      {
        ${namespace}.services.github-runners = {
          enable = true;
          dataDir = "/Volumes/RunnerData";
          instances = {
            build = { inherit url; };
            check = {
              inherit url;
              name = "check-mac";
              user = "cat";
              group = "staff";
              ephemeral = true;
              replace = false;
              extraLabels = [ "test" ];
              extraPackages = [ srvPkgs.jq ];
              extraEnvironment.GOPATH = "/Users/cat/go";
              workDir = "/Volumes/RunnerData/check-work";
              secretName = "custom/token";
              serviceOverrides.Nice = 5;
            };
          };
        };
      }
    ];
  };
  ext = external.config;
  buildDaemon = ext.launchd.daemons.github-runner-build.serviceConfig;
  checkDaemon = ext.launchd.daemons.github-runner-check.serviceConfig;

  # Explicit module options next to direct upstream definitions, which win
  # over the cattery defaults.
  custom = evalDarwin {
    modules = [
      {
        ${namespace} = {
          brew = {
            enable = true;
            taps = [ "apple/apple" ];
            masApps.Xcode = 497799835;
            cleanup = "zap";
            extraOptions = {
              global.autoUpdate = false;
              prefix = "/usr/local";
            };
          };
          system = {
            sudoTouch = {
              enable = true;
              reattach = true;
              watchIdAuth = true;
            };
            power = {
              enable = true;
              sleep = {
                display = 10;
                allowSleepByPowerButton = false;
              };
              extraOptions.restartAfterFreeze = false;
            };
          };
          nix.enable = true;
          services.sing-box = {
            enable = true;
            settings.outbounds = [ { password._secret = "/run/secrets/sing-box"; } ];
          };
        };
        homebrew.onActivation.autoUpdate = false;
        security.pam.services.sudo_local.touchIdAuth = false;
        nix.optimise.automatic = false;
        users.users.cat.uid = 502;
        system.primaryUser = "admin";
      }
    ];
  };
  cst = custom.config;

  # Standalone Home Manager on macOS and Linux.
  homeWith =
    system:
    (evalHome {
      inherit system;
      modules = [
        {
          ${namespace}.cli-apps = {
            cloudflared.enable = true;
            dev-kit.git.enable = true;
          };
        }
      ];
    }).config;
  darwinHome = homeWith darwinSystem;
  linuxHome = homeWith linuxSystem;
  homePackages = home: map lib.getName home.home.packages;

  standalone = evalDarwin {
    withPurr = false;
    bundle = thirdPartyModules "darwin" ++ [
      self.darwinModules.brew
      self.darwinModules.secrets
    ];
    modules = [
      {
        system.primaryUser = "cat";
        ${namespace} = {
          brew.enable = true;
          secrets = {
            secretsPath = "/secrets";
            hosts.global.files.token = { };
          };
        };
      }
    ];
  };
in
mkSuite {
  evaluation = [
    (test "has no failing assertions" (assertEq (failedAssertions plain) [ ]))
    (test "has no warnings" (assertEq plain.config.warnings [ ]))
    (test "instantiates the darwin system" (assertTrue (lib.hasSuffix ".drv" plain.system.drvPath)))
    (test "evaluates for aarch64-darwin" (
      assertEq plain.config.nixpkgs.hostPlatform.system "aarch64-darwin"
    ))
  ];

  user = [
    (test "creates the macOS user" (
      assertSubset plain.config.users.users.cat {
        uid = 501;
        home = "/Users/cat";
      }
    ))
    (test "uses the login shell from settings" (
      assertEq (lib.getName plain.config.users.users.cat.shell) "zsh"
    ))
    (test "makes the user the primary user" (assertEq plain.config.system.primaryUser "cat"))
    (test "keeps root in /var/root" (assertEq root.config.users.users.root.home "/var/root"))
    (test "gives root UID 0" (assertEq root.config.users.users.root.uid 0))
    (test "lets hosts override the UID" (
      assertEq
        [
          cst.users.users.cat.uid
          cst.${namespace}.user.uid
        ]
        [ 502 502 ]
    ))
    (test "lets hosts override the primary user" (assertEq cst.system.primaryUser "admin"))
  ];

  homeManager = [
    (test "injects the user into the bridged home" (
      assertSubset plain.config.home-manager.users.cat.home {
        username = "cat";
        homeDirectory = "/Users/cat";
      }
    ))
    (test "forwards home.extraOptions" (
      assertEq cfg.home-manager.users.cat.home.sessionVariables.CATTERY "1"
    ))
  ];

  rooms = [
    (test "basis has no failing assertions" (assertEq (failedAssertions basis) [ ]))
    (test "basis enables nix, OpenSSH client and ulimit" (
      assertEq
        [
          bs.${namespace}.nix.enable
          bs.${namespace}.cli-apps.openssh.enable
          bs.${namespace}.system.ulimit.enable
          bs.${namespace}.system.ulimit.openFilesLimit
        ]
        [ true true true 4096 ]
    ))
    (test "basis raises the open files limit" (
      assertTrue (lib.hasInfix "ulimit -n 4096" bs.environment.extraInit)
    ))
    (test "basis leaves out the desktop modules" (
      assertEq
        [
          bs.${namespace}.room.desktop.basis.enable
          bs.${namespace}.brew.enable
          bs.${namespace}.system.sudoTouch.enable
          bs.${namespace}.system.useful.enable
          bs.${namespace}.system.fonts.enable
          bs.homebrew.enable
          bs.security.pam.services.sudo_local.touchIdAuth
        ]
        [
          false
          false
          false
          false
          false
          false
          false
        ]
    ))
    (test "desktop.basis has no failing assertions" (assertEq (failedAssertions desktopBasis) [ ]))
    (test "desktop.basis enables basis and the desktop modules" (
      assertEq
        [
          desk.${namespace}.room.basis.enable
          desk.${namespace}.brew.enable
          desk.${namespace}.system.sudoTouch.enable
          desk.${namespace}.system.useful.enable
          desk.${namespace}.system.fonts.enable
          desk.homebrew.enable
          desk.security.pam.services.sudo_local.touchIdAuth
        ]
        [
          true
          true
          true
          true
          true
          true
          true
        ]
    ))
    (test "desktop.dev inherits both general rooms" (
      assertSubset cfg.${namespace}.room {
        general.enable = true;
        desktop.general.enable = true;
      }
    ))
    (test "server inherits general" (assertTrue srv.${namespace}.room.general.enable))
    (test "desktop.dev has no failing assertions" (assertEq (failedAssertions dev) [ ]))
    (test "desktop.dev instantiates the darwin system" (
      assertTrue (lib.hasSuffix ".drv" dev.system.drvPath)
    ))
    (test "desktop.dev enables desktop.basis, basis and FIDO2" (
      assertEq
        [
          cfg.${namespace}.room.desktop.basis.enable
          cfg.${namespace}.room.basis.enable
          cfg.${namespace}.cli-apps.security.fido2.enable
        ]
        [ true true true ]
    ))
    (test "desktop.dev enables Homebrew with the requested casks" (
      assertEq
        {
          inherit (cfg.homebrew) enable;
          casks = map (c: c.name) cfg.homebrew.casks;
        }
        {
          enable = true;
          casks = [ "iina" ];
        }
    ))
    (test "desktop.dev enables Touch ID for sudo" (
      assertTrue cfg.security.pam.services.sudo_local.touchIdAuth
    ))
    (test "desktop.dev raises the open files limit" (
      assertTrue (lib.hasInfix "ulimit -n 4096" cfg.environment.extraInit)
    ))
    (test "enables sshd on request" (assertTrue cfg.services.openssh.enable))
    (test "server has no failing assertions" (assertEq (failedAssertions server) [ ]))
    (test "server has no warnings" (assertEq srv.warnings [ ]))
    (test "server instantiates the darwin system" (
      assertTrue (lib.hasSuffix ".drv" server.system.drvPath)
    ))
    (test "server inherits basis and enables sshd and power settings" (
      assertEq
        [
          srv.${namespace}.room.basis.enable
          srv.${namespace}.nix.enable
          srv.${namespace}.services.openssh.enable
          srv.services.openssh.enable
          srv.${namespace}.cli-apps.openssh.enable
          srv.${namespace}.system.ulimit.enable
          srv.${namespace}.system.power.enable
        ]
        [
          true
          true
          true
          true
          true
          true
          true
        ]
    ))
    (test "server raises the open files limit" (
      assertTrue (lib.hasInfix "ulimit -n 4096" srv.environment.extraInit)
    ))
    (test "server leaves out the desktop modules" (
      assertEq
        [
          srv.${namespace}.room.desktop.basis.enable
          srv.${namespace}.brew.enable
          srv.${namespace}.system.sudoTouch.enable
          srv.${namespace}.system.useful.enable
          srv.${namespace}.system.fonts.enable
          srv.homebrew.enable
          srv.security.pam.services.sudo_local.touchIdAuth
        ]
        [
          false
          false
          false
          false
          false
          false
          false
        ]
    ))
    (test "server keeps the Finder defaults unset" (
      assertEq srv.system.defaults.finder.AppleShowAllFiles null
    ))
  ];

  power = [
    (test "leaves the power settings unset by default" (
      assertEq plain.config.power {
        restartAfterPowerFailure = null;
        restartAfterFreeze = null;
        sleep = {
          computer = null;
          display = null;
          harddisk = null;
          allowSleepByPowerButton = null;
        };
      }
    ))
    (test "server restarts after failures and never sleeps" (
      assertEq srv.power {
        restartAfterPowerFailure = true;
        restartAfterFreeze = true;
        sleep = {
          computer = "never";
          display = "never";
          harddisk = "never";
          allowSleepByPowerButton = false;
        };
      }
    ))
    (test "server keeps caffeinate running" (
      assertSubset srv.launchd.daemons.keepawake.serviceConfig {
        ProgramArguments = [
          "/usr/bin/caffeinate"
          "-d"
          "-i"
          "-m"
          "-s"
        ];
        RunAtLoad = true;
        KeepAlive = true;
      }
    ))
    (test "accepts custom flags" (
      assertEq awake.launchd.daemons.keepawake.serviceConfig.ProgramArguments [
        "/usr/bin/caffeinate"
        "-i"
      ]
    ))
    (test "allows disabling the server daemon" (assertFalse (displayOnly.launchd.daemons ? keepawake)))
    (test "disables the screensaver for either always-on setting" (
      assertEq
        (map (host: host.system.defaults.CustomUserPreferences."com.apple.screensaver".idleTime or null) [
          srv
          displayOnly
          awake
          cst
        ])
        [
          0
          0
          0
          null
        ]
    ))
    (test "server writes the systemsetup calls" (
      assertEq
        (map (lib.flip lib.hasInfix srv.system.activationScripts.power.text) [
          "systemsetup -setRestartPowerFailure \\\n  'on'"
          "systemsetup -setRestartFreeze \\\n  'on'"
          "systemsetup -setComputerSleep 'never'"
          "systemsetup -setDisplaySleep 'never'"
          "systemsetup -setAllowPowerButtonToSleepComputer \\\n  'off'"
          "systemsetup -setHardDiskSleep 'never'"
        ])
        [
          true
          true
          true
          true
          true
          true
        ]
    ))
    (test "maps the options and merges extraOptions" (
      assertEq cst.power {
        restartAfterPowerFailure = null;
        restartAfterFreeze = false;
        sleep = {
          computer = null;
          display = 10;
          harddisk = null;
          allowSleepByPowerButton = false;
        };
      }
    ))
  ];

  runners = [
    (test "skips disabled instances and leaves secrets disabled for explicit tokens" (
      assertEq
        [
          (builtins.attrNames localRunner.services.github-runners)
          localRunner.${namespace}.secrets.enable
        ]
        [
          [ "local" ]
          false
        ]
    ))
    (test "keeps upstream storage without dataDir" (
      assertSubset localRunner.services.github-runners.local {
        inherit url;
        enable = true;
        name = "local";
        replace = true;
        ephemeral = false;
        workDir = null;
        user = null;
        group = null;
        tokenFile = "/run/secrets/local.token";
      }
    ))
    (test "uses the upstream log path without dataDir" (
      assertEq localRunner.launchd.daemons.github-runner-local.serviceConfig.StandardOutPath "/var/log/github-runners/local/launchd-stdout.log"
    ))
    (test "external runners have no failing assertions" (assertEq (failedAssertions external) [ ]))
    (test "external runners instantiate" (assertTrue (lib.hasSuffix ".drv" external.system.drvPath)))
    (test "registers tokens for the service accounts" (
      assertSubset ext.age.secrets {
        "hosts/cattery-darwin/global/github-runner/build.token" = {
          owner = "_github-runner";
          mode = "0400";
        };
        "hosts/cattery-darwin/global/custom/token" = {
          owner = "cat";
          mode = "0400";
        };
      }
    ))
    (test "uses the resolved agenix paths" (
      assertEq
        [ ext.services.github-runners.build.tokenFile ext.services.github-runners.check.tokenFile ]
        [
          ext.age.secrets."hosts/cattery-darwin/global/github-runner/build.token".path
          ext.age.secrets."hosts/cattery-darwin/global/custom/token".path
        ]
    ))
    (test "adds extra packages to the runner path" (
      assertTrue (
        lib.elem "${srvPkgs.jq}/bin" (lib.splitString ":" checkDaemon.EnvironmentVariables.PATH)
      )
    ))
    (test "keeps launchd logs off /Volumes and redirects caches" (
      assertSubset buildDaemon {
        StandardOutPath = "/var/log/github-runners/build/launchd-stdout.log";
        StandardErrorPath = "/var/log/github-runners/build/launchd-stderr.log";
        EnvironmentVariables = {
          TMPDIR = "/Volumes/RunnerData/runners/build/tmp";
          XDG_CACHE_HOME = "/Volumes/RunnerData/cache/_github-runner/xdg";
          CARGO_HOME = "/Volumes/RunnerData/cache/_github-runner/cargo";
          RUSTUP_HOME = "/Volumes/RunnerData/cache/_github-runner/rustup";
          GOCACHE = "/Volumes/RunnerData/cache/_github-runner/go-build";
          NPM_CONFIG_CACHE = "/Volumes/RunnerData/cache/_github-runner/npm";
          GOPATH = "/Volumes/RunnerData/cache/_github-runner/go";
          HOMEBREW_CACHE = "/Volumes/RunnerData/cache/_github-runner/homebrew";
        };
      }
    ))
    (test "uses dedicated work directories and respects overrides" (
      assertSubset ext.services.github-runners {
        build.workDir = "/Volumes/RunnerData/runners/build/_work";
        check = {
          name = "check-mac";
          workDir = "/Volumes/RunnerData/check-work";
          ephemeral = true;
          replace = false;
          extraLabels = [ "test" ];
        };
      }
    ))
    (test "forwards launchd and environment overrides" (
      assertSubset checkDaemon {
        Nice = 5;
        UserName = "cat";
        GroupName = "staff";
        EnvironmentVariables.GOPATH = "/Users/cat/go";
      }
    ))
    (test "guards directory creation and sets ownership before launchd" (
      assertTrue (
        lib.all (part: lib.hasInfix part ext.system.activationScripts.launchd.text) [
          "if [ -d /Volumes/RunnerData ]"
          "/usr/bin/stat -f %d /Volumes"
          "-o cat -g staff"
          "runners/build/tmp runners/build/logs runners/build/_work"
          "runners/check/tmp runners/check/logs check-work"
          "cache/cat/cargo"
        ]
      )
    ))
  ];

  sudoTouch = [
    (test "is a no-op when disabled" (
      assertSubset plain.config.security.pam.services.sudo_local {
        touchIdAuth = false;
        reattach = false;
        watchIdAuth = false;
        text = "";
      }
    ))
    (test "desktop.basis keeps reattach and Apple Watch off" (
      assertSubset desk.security.pam.services.sudo_local {
        touchIdAuth = true;
        reattach = false;
        watchIdAuth = false;
      }
    ))
    (test "maps reattach and watchIdAuth" (
      assertSubset cst.security.pam.services.sudo_local {
        reattach = true;
        watchIdAuth = true;
      }
    ))
    (test "lets direct sudo_local definitions win" (
      assertFalse cst.security.pam.services.sudo_local.touchIdAuth
    ))
    (test "writes the reattach and Apple Watch PAM lines" (
      assertEq
        (map (lib.flip lib.hasInfix cst.security.pam.services.sudo_local.text) [
          "pam_reattach.so"
          "pam_watchid.so"
          "pam_tid.so"
        ])
        [
          true
          true
          false
        ]
    ))
  ];

  brew = [
    (test "uses the configured Homebrew prefix" (
      assertEq
        [ cst.environment.variables.BREW_HOME (lib.hasPrefix "/usr/local/bin:" cst.environment.systemPath) ]
        [ "/usr/local" true ]
    ))
    (test "updates and upgrades on activation by default" (
      assertSubset cfg.homebrew.onActivation {
        autoUpdate = true;
        upgrade = true;
        cleanup = "none";
      }
    ))
    (test "lets hosts override the activation defaults" (
      assertSubset cst.homebrew.onActivation {
        autoUpdate = false;
        upgrade = true;
        cleanup = "zap";
      }
    ))
    (test "maps taps and Mac App Store apps" (
      assertEq
        {
          taps = map (t: t.name) cst.homebrew.taps;
          inherit (cst.homebrew) masApps;
        }
        {
          taps = [ "apple/apple" ];
          masApps.Xcode = 497799835;
        }
    ))
    (test "writes taps and apps to the Brewfile" (
      assertEq
        (map (lib.flip lib.hasInfix cst.homebrew.brewfile) [
          ''tap "apple/apple"''
          ''mas "Xcode", id: 497799835''
        ])
        [
          true
          true
        ]
    ))
    (test "merges extraOptions into homebrew" (assertFalse cst.homebrew.global.autoUpdate))
  ];

  useful = [
    (test "sets the typed Finder defaults" (
      assertSubset cfg.system.defaults.finder {
        AppleShowAllFiles = true;
        ShowExternalHardDrivesOnDesktop = false;
        ShowHardDrivesOnDesktop = false;
        ShowMountedServersOnDesktop = false;
        ShowRemovableMediaOnDesktop = false;
      }
    ))
    (test "sets the typed desktopservices defaults" (
      assertEq cfg.system.defaults.desktopservices {
        DSDontWriteNetworkStores = true;
        DSDontWriteUSBStores = true;
      }
    ))
    (test "keeps only untyped keys in CustomUserPreferences" (
      assertEq (builtins.attrNames cfg.system.defaults.CustomUserPreferences) [
        "com.apple.AdLib"
        "com.apple.ImageCapture"
        "com.apple.TimeMachine"
      ]
    ))
  ];

  wgQuick = [
    (test "installs wireguard-go next to wireguard-tools" (
      assertSubset
        {
          tools = lib.elem "wireguard-tools" packageNames;
          go = lib.elem "wireguard-go" packageNames;
        }
        {
          tools = true;
          go = true;
        }
    ))
    (test "puts the store paths on the daemon PATH" (
      assertEq wg.EnvironmentVariables.PATH (
        lib.concatStringsSep ":" [
          "${srvPkgs.wireguard-tools}/bin"
          "${srvPkgs.wireguard-go}/bin"
          "/usr/bin"
          "/bin"
          "/usr/sbin"
          "/sbin"
        ]
      )
    ))
    (test "has no unexpanded variables in the plist" (assertFalse (lib.hasInfix "$" wgPlist)))
    (test "brings the interface up from /etc/wireguard" (
      assertEq (lib.last wg.ProgramArguments) "/bin/wait4path /nix/store && exec ${srvPkgs.wireguard-tools}/bin/wg-quick up /etc/wireguard/wg0.conf"
    ))
    (test "retries until the interface is up" (
      assertSubset wg {
        KeepAlive.SuccessfulExit = false;
        RunAtLoad = true;
      }
    ))
    (test "logs below /var/log" (
      assertSubset wg {
        StandardOutPath = "/var/log/wg-quick-wg0.log";
        StandardErrorPath = "/var/log/wg-quick-wg0.log";
      }
    ))
  ];

  singBox = [
    (test "runs sing-box with the /etc config" (
      assertEq singBox.ProgramArguments [
        "/bin/sh"
        "-c"
        "/bin/wait4path /nix/store && exec ${lib.getExe srvPkgs.sing-box} -D /var/lib/sing-box run -c /etc/sing-box/config.json"
      ]
    ))
    (test "keeps the daemon alive and logs below /var/log" (
      assertSubset singBox {
        KeepAlive = true;
        RunAtLoad = true;
        StandardOutPath = "/var/log/sing-box.log";
        StandardErrorPath = "/var/log/sing-box.log";
      }
    ))
    (test "installs the package" (assertTrue (lib.elem "sing-box" packageNames)))
    (test "writes the settings to /etc/sing-box/config.json" (
      assertEq (builtins.fromJSON srv.environment.etc."sing-box/config.json".text) {
        log.level = "info";
      }
    ))
    (test "rejects _secret settings" (
      assertEq (failedAssertions custom) [
        "${namespace}.services.sing-box.settings: `_secret` is only supported on Linux."
      ]
    ))
  ];

  home = [
    (test "installs cloudflared on macOS" (
      assertTrue (lib.elem "cloudflared" (homePackages darwinHome))
    ))
    (test "uses the macOS keychain for Git credentials" (
      assertEq darwinHome.programs.git.settings.credential.helper "osxkeychain"
    ))
    (test "skips libsecret on macOS" (assertFalse (lib.elem "libsecret" (homePackages darwinHome))))
    (test "keeps the libsecret helper on Linux" (
      assertEq linuxHome.programs.git.settings.credential.helper "/etc/profiles/per-user/$(whoami)/bin/git-credential-libsecret"
    ))
  ];

  nix = [
    (test "uses the admin group for the encrypted Nix include" (
      assertSubset secretHost.age.secrets."hosts/cattery-darwin/global/nix/encrypted.conf" {
        owner = "root";
        group = "admin";
        mode = "0440";
      }
    ))
    (test "keeps the encrypted Nix include symlink and skips the Linux group" (
      assertEq
        [
          secretHost.environment.etc."nix/encrypted.conf".source
          (secretHost.users.groups ? nix-secrets)
        ]
        [
          "${secretHost.age.secretsDir}/hosts/cattery-darwin/global/nix/encrypted.conf"
          false
        ]
    ))
    (test "uses GID zero for a root secret without a configured group" (
      assertSubset secretHost.age.secrets."hosts/cattery-darwin/global/token" {
        owner = "root";
        group = "0";
      }
    ))
    (test "collects garbage weekly through launchd" (
      assertSubset cfg.nix.gc {
        automatic = true;
        options = "--delete-older-than 30d";
        interval = {
          Weekday = 1;
          Hour = 4;
          Minute = 0;
        };
      }
    ))
    (test "optimises the store through launchd" (
      assertEq
        [
          cfg.nix.optimise.automatic
          (cfg.launchd.daemons ? nix-optimise)
        ]
        [ true true ]
    ))
    (test "lets hosts turn store optimisation off" (assertFalse cst.nix.optimise.automatic))
    (test "points the beans registry at develop-templates" (
      assertEq cfg.nix.registry.beans.to {
        type = "github";
        owner = "nixcafe";
        repo = "develop-templates";
      }
    ))
  ];

  standalone = [
    (test "evaluates partial bundles without purr" (assertEq (failedAssertions standalone) [ ]))
    (test "instantiates the darwin system" (
      assertTrue (lib.hasSuffix ".drv" standalone.system.drvPath)
    ))
    (test "falls back to localhost for host secrets" (
      assertEq standalone.config.${namespace}.secrets.hosts.global.files.token.secretName
        "hosts/localhost/global/token"
    ))
  ];
}
