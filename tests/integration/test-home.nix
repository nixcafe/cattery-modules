# Standalone Home Manager configurations on x86_64-linux and aarch64-darwin,
# with and without purr.
{
  lib,
  helpers,
  ...
}:
let
  inherit (helpers)
    assertEq
    assertNoAttr
    assertSubset
    assertTrue
    darwinSystem
    evalHome
    failedAssertions
    linuxSystem
    mkSuite
    namespace
    test
    ;

  isDrv = lib.hasSuffix ".drv";

  # Evaluates a home with `room.<name>` enabled, `name` being dotted.
  room =
    args: name:
    evalHome (
      args
      // {
        modules = [
          { ${namespace} = lib.setAttrByPath ([ "room" ] ++ lib.splitString "." name ++ [ "enable" ]) true; }
        ];
      }
    );

  rooms = [
    "basis"
    "general"
    "container"
    "server-mini"
    "server"
    "server.nas"
    "game"
    "desktop.basis"
    "desktop.general"
    "desktop.dev"
    "desktop.game"
    "desktop.wsl"
  ];

  # Rooms whose home does not evaluate cleanly or instantiate.
  brokenRooms =
    args:
    lib.filter (
      name:
      let
        home = room args name;
      in
      failedAssertions home != [ ] || !isDrv home.activationPackage.drvPath
    ) rooms;

  # The same home with and without purr, for one platform.
  platform =
    system:
    let
      withPurr = evalHome { inherit system; };
      standalone = evalHome {
        inherit system;
        withPurr = false;
      };
    in
    [
      (test "has no failing assertions" (assertEq (failedAssertions withPurr) [ ]))
      (test "has no warnings" (assertEq withPurr.config.warnings [ ]))
      (test "instantiates the activation package" (assertTrue (isDrv withPurr.activationPackage.drvPath)))
      (test "evaluates without purr" (assertEq (failedAssertions standalone) [ ]))
      (test "instantiates the same activation package without purr" (
        assertEq standalone.activationPackage.drvPath withPurr.activationPackage.drvPath
      ))
      (test "targets the requested platform" (assertEq withPurr.pkgs.stdenv.hostPlatform.system system))
    ];

  linuxHome = (evalHome { }).config;
  darwinHome = (evalHome { system = darwinSystem; }).config;

  custom = evalHome {
    modules = [
      {
        home.homeDirectory = "/srv/cat";
        ${namespace}.user = {
          injectHomeUser = false;
          addToAccounts = true;
          settings = {
            realName = "Cat";
            email = {
              address = "cat@example.com";
              imap.host = "imap.example.com";
              smtp.host = "smtp.example.com";
            };
          };
          calendar = [
            {
              remote = {
                type = "caldav";
                url = "https://dav.example.com";
              };
            }
          ];
        };
      }
    ];
  };
  account = custom.config.accounts.email.accounts.cat;

  calendar = evalHome {
    modules = [
      {
        ${namespace}.user = {
          addToAccounts = true;
          calendar = [ { } ];
        };
      }
    ];
  };

  secrets = evalHome {
    modules = [
      {
        ${namespace} = {
          secrets.enable = true;
          cli-apps.ssh = {
            enable = true;
            includeNames = [ "work" ];
          };
        };
      }
    ];
  };
  sshSecret = "shared/users/cat/ssh/work";

  harunaHome =
    system:
    evalHome {
      inherit system;
      modules = [ { ${namespace}.apps.haruna.enable = true; } ];
    };
  customHaruna = evalHome {
    modules = [
      (
        { pkgs, ... }:
        {
          ${namespace}.apps.haruna = {
            enable = true;
            persistence = false;
            package = pkgs.writeShellScriptBin "custom-haruna" "";
          };
        }
      )
    ];
  };
  devWithoutHaruna = evalHome {
    modules = [
      {
        ${namespace} = {
          room.desktop.dev.enable = true;
          apps.haruna.enable = false;
        };
      }
    ];
  };
  harunaState =
    home:
    let
      inherit (home.config.${namespace}.system.impermanence) xdg;
    in
    {
      installed = builtins.elem "haruna" (map lib.getName home.config.home.packages);
      configDir = builtins.elem "haruna" xdg.config.directories;
      dataDir = builtins.elem "haruna" xdg.data.directories;
    };
  noHaruna = {
    installed = false;
    configDir = false;
    dataDir = false;
  };

  devStandalone = room {
    system = darwinSystem;
    withPurr = false;
  } "desktop.dev";
  devWithPurr = room { system = darwinSystem; } "desktop.dev";

  jsHome =
    system:
    evalHome {
      inherit system;
      modules = [ { ${namespace}.cli-apps.dev-kit.javascript.enable = true; } ];
    };
  jsLinux = jsHome linuxSystem;
  jsDarwin = jsHome darwinSystem;
  jsXdg = evalHome {
    modules = [
      {
        xdg.enable = true;
        ${namespace}.cli-apps.dev-kit.javascript = {
          enable = true;
          needs = [
            "pnpm"
            "yarn"
            "bun"
            "deno"
          ];
        };
      }
    ];
  };
  jsCustom = evalHome {
    modules = [
      (
        { pkgs, ... }:
        {
          ${namespace}.cli-apps.dev-kit.javascript = {
            enable = true;
            nodejs = pkgs.nodejs_24;
            needs = [
              "deno"
              "ni"
            ];
            dprint = false;
            persistence = false;
          };
        }
      )
    ];
  };
  jsPackageNames = home: map lib.getName home.config.home.packages;
  jsImpermanence = home: home.config.${namespace}.system.impermanence;

  codexHome =
    system:
    evalHome {
      inherit system;
      modules = [ { ${namespace}.cli-apps.tool.codex.enable = true; } ];
    };
  codexLinux = codexHome linuxSystem;
  codexDarwin = codexHome darwinSystem;

  qwenCodeHome =
    system:
    evalHome {
      inherit system;
      modules = [ { ${namespace}.cli-apps.tool.qwen-code.enable = true; } ];
    };
  qwenCodeLinux = qwenCodeHome linuxSystem;
  qwenCodeDarwin = qwenCodeHome darwinSystem;

  cursorCliHome =
    system:
    evalHome {
      inherit system;
      modules = [ { ${namespace}.cli-apps.tool.cursor-cli.enable = true; } ];
    };
  cursorCliLinux = cursorCliHome linuxSystem;
  cursorCliDarwin = cursorCliHome darwinSystem;
in
mkSuite {
  linux = platform linuxSystem;
  darwin = platform darwinSystem;

  user = [
    (test "injects the Linux user and home" (
      assertSubset linuxHome.home {
        username = "cat";
        homeDirectory = "/home/cat";
      }
    ))
    (test "injects the macOS user and home" (
      assertSubset darwinHome.home {
        username = "cat";
        homeDirectory = "/Users/cat";
      }
    ))
    (test "mirrors the home directory" (assertEq linuxHome.${namespace}.user.home "/home/cat"))
    (test "keeps an explicit home when injection is off" (
      assertEq custom.config.home.homeDirectory "/srv/cat"
    ))
  ];

  accounts = [
    (test "has no failing assertions" (assertEq (failedAssertions custom) [ ]))
    (test "adds the primary email account" (
      assertSubset account {
        address = "cat@example.com";
        realName = "Cat";
        userName = "cat@example.com";
        primary = true;
        imap.host = "imap.example.com";
      }
    ))
    (test "uses STARTTLS on the submission port" (
      assertSubset account.smtp {
        host = "smtp.example.com";
        port = 587;
        tls.useStartTls = true;
      }
    ))
    (test "names calendar accounts after the user" (
      assertEq (builtins.attrNames custom.config.accounts.calendar.accounts) [ "cat-calendar" ]
    ))
    (test "stores calendars below the home directory" (
      assertEq calendar.config.accounts.calendar.accounts.cat-calendar.local.path "/home/cat/.calendar/cat-calendar"
    ))
  ];

  secrets = [
    (test "has no failing assertions" (assertEq (failedAssertions secrets) [ ]))
    (test "maps app secrets into the shared user scope" (
      assertEq (builtins.attrNames secrets.config.${namespace}.secrets.files) [ sshSecret ]
    ))
    (test "hands the secret to agenix" (
      assertSubset secrets.config.age.secrets.${sshSecret} {
        file = "/home/cat/agenix/${sshSecret}.age";
        mode = "0400";
      }
    ))
    (test "includes the decrypted file in the ssh config" (
      assertEq secrets.config.programs.ssh.includes [ "\${XDG_RUNTIME_DIR}/agenix/${sshSecret}" ]
    ))
    (test "installs the agenix CLI" (
      assertTrue (builtins.elem "agenix" (map lib.getName secrets.config.home.packages))
    ))
  ];

  haruna = [
    (test "installs and persists on Linux" (
      assertEq (harunaState (harunaHome linuxSystem)) {
        installed = true;
        configDir = true;
        dataDir = true;
      }
    ))
    (test "uses a custom package" (
      assertTrue (builtins.elem "custom-haruna" (map lib.getName customHaruna.config.home.packages))
    ))
    (test "skips default package and persistence when overridden" (
      assertEq (harunaState customHaruna) noHaruna
    ))
    (test "enabled by desktop.dev" (
      assertTrue (room { } "desktop.dev").config.${namespace}.apps.haruna.enable
    ))
    (test "lets desktop.dev disable it" (assertEq (harunaState devWithoutHaruna) noHaruna))
    (test "skips package and persistence on macOS" (
      assertEq (harunaState (harunaHome darwinSystem)) noHaruna
    ))
    (test "desktop.dev skips it on macOS" (assertEq (harunaState devWithPurr) noHaruna))
  ];

  javascript = [
    (test "has no failing assertions with defaults" (assertEq (failedAssertions jsLinux) [ ]))
    (test "installs nodejs_latest and default tools without corepack" (
      assertEq
        {
          nodejsLatest = builtins.elem jsLinux.pkgs.nodejs_latest.drvPath (
            map (p: p.drvPath) jsLinux.config.home.packages
          );
          pnpm = builtins.elem "pnpm" (jsPackageNames jsLinux);
          yarn = builtins.elem "yarn-berry" (jsPackageNames jsLinux);
          bun = builtins.elem "bun" (jsPackageNames jsLinux);
          dprint = builtins.elem "dprint" (jsPackageNames jsLinux);
          corepack = lib.any (lib.hasPrefix "corepack") (jsPackageNames jsLinux);
        }
        {
          nodejsLatest = true;
          pnpm = true;
          yarn = true;
          bun = true;
          dprint = true;
          corepack = false;
        }
    ))
    (test "sets Linux session variables and paths for pnpm and bun" (
      assertEq
        {
          inherit (jsLinux.config.home.sessionVariables) PNPM_HOME BUN_INSTALL;
          hasDeno = jsLinux.config.home.sessionVariables ? DENO_INSTALL_ROOT;
          pnpmBinPath = builtins.elem "$PNPM_HOME/bin" jsLinux.config.home.sessionPath;
          pnpmRootPath = builtins.elem "$PNPM_HOME" jsLinux.config.home.sessionPath;
          bunPath = builtins.elem "$BUN_INSTALL/bin" jsLinux.config.home.sessionPath;
        }
        {
          PNPM_HOME = "$HOME/.local/share/pnpm";
          BUN_INSTALL = "$HOME/.local/share/bun";
          hasDeno = false;
          pnpmBinPath = true;
          pnpmRootPath = false;
          bunPath = true;
        }
    ))
    (test "persists default directories when xdg is disabled" (
      let
        imp = jsImpermanence jsLinux;
      in
      assertEq
        {
          home = map (d: builtins.elem d imp.directories) [
            ".npm"
            ".yarn"
          ];
          cache = map (d: builtins.elem d imp.xdg.cache.directories) [
            "pnpm"
            "dprint"
            "node"
            "yarn"
            ".bun"
            "deno"
          ];
          config = map (d: builtins.elem d imp.xdg.config.directories) [
            "pnpm"
            "dprint"
          ];
          data = map (d: builtins.elem d imp.xdg.data.directories) [
            "pnpm"
            "bun"
            "yarn"
            "deno"
          ];
          state = builtins.elem "pnpm" imp.xdg.state.directories;
        }
        {
          home = [
            true
            true
          ];
          cache = [
            true
            true
            false
            false
            false
            false
          ];
          config = [
            true
            true
          ];
          data = [
            true
            true
            false
            false
          ];
          state = true;
        }
    ))
    (test "persists yarn in xdg data and configures deno when enabled" (
      let
        imp = jsImpermanence jsXdg;
      in
      assertEq
        {
          assertions = failedAssertions jsXdg;
          inherit (jsXdg.config.home.sessionVariables) DENO_INSTALL_ROOT;
          denoPath = builtins.elem "$DENO_INSTALL_ROOT/bin" jsXdg.config.home.sessionPath;
          home = map (d: builtins.elem d imp.directories) [
            ".npm"
            ".yarn"
          ];
          cache = map (d: builtins.elem d imp.xdg.cache.directories) [
            "pnpm"
            "deno"
            "dprint"
            "node"
            "yarn"
            ".bun"
          ];
          config = map (d: builtins.elem d imp.xdg.config.directories) [
            "pnpm"
            "dprint"
          ];
          data = map (d: builtins.elem d imp.xdg.data.directories) [
            "pnpm"
            "yarn"
            "bun"
            "deno"
          ];
          state = builtins.elem "pnpm" imp.xdg.state.directories;
        }
        {
          assertions = [ ];
          DENO_INSTALL_ROOT = "$HOME/.local/share/deno";
          denoPath = true;
          home = [
            true
            false
          ];
          cache = [
            true
            true
            true
            false
            false
            false
          ];
          config = [
            true
            true
          ];
          data = [
            true
            true
            true
            true
          ];
          state = true;
        }
    ))
    (test "installs only custom nodejs and requested tools" (
      let
        drvPaths = map (p: p.drvPath) jsCustom.config.home.packages;
        names = jsPackageNames jsCustom;
      in
      assertEq
        {
          assertions = failedAssertions jsCustom;
          nodejs24 = builtins.elem jsCustom.pkgs.nodejs_24.drvPath drvPaths;
          nodejsLatest = builtins.elem jsCustom.pkgs.nodejs_latest.drvPath drvPaths;
          present = map (n: builtins.elem n names) [
            "deno"
            "ni"
          ];
          absent = map (n: builtins.elem n names) [
            "pnpm"
            "yarn-berry"
            "bun"
            "dprint"
          ];
          corepack = lib.any (lib.hasPrefix "corepack") names;
        }
        {
          assertions = [ ];
          nodejs24 = true;
          nodejsLatest = false;
          present = [
            true
            true
          ];
          absent = [
            false
            false
            false
            false
          ];
          corepack = false;
        }
    ))
    (test "omits PNPM_HOME when pnpm is not requested" (
      assertNoAttr "PNPM_HOME" jsCustom.config.home.sessionVariables
    ))
    (test "omits BUN_INSTALL when bun is not requested" (
      assertNoAttr "BUN_INSTALL" jsCustom.config.home.sessionVariables
    ))
    (test "sets DENO_INSTALL_ROOT and omits unused session paths" (
      assertEq
        {
          inherit (jsCustom.config.home.sessionVariables) DENO_INSTALL_ROOT;
          denoPath = builtins.elem "$DENO_INSTALL_ROOT/bin" jsCustom.config.home.sessionPath;
          unusedPaths = lib.any (p: builtins.elem p jsCustom.config.home.sessionPath) [
            "$PNPM_HOME"
            "$PNPM_HOME/bin"
            "$BUN_INSTALL/bin"
          ];
        }
        {
          DENO_INSTALL_ROOT = "$HOME/.local/share/deno";
          denoPath = true;
          unusedPaths = false;
        }
    ))
    (test "skips impermanence entries when persistence is disabled" (
      let
        imp = jsImpermanence jsCustom;
      in
      assertEq
        {
          home = lib.any (d: builtins.elem d imp.directories) [
            ".npm"
            ".yarn"
          ];
          cache = lib.any (d: builtins.elem d imp.xdg.cache.directories) [
            "node"
            "pnpm"
            "yarn"
            "deno"
            "dprint"
            ".bun"
          ];
          config = lib.any (d: builtins.elem d imp.xdg.config.directories) [
            "pnpm"
            "dprint"
          ];
          data = lib.any (d: builtins.elem d imp.xdg.data.directories) [
            "pnpm"
            "yarn"
            "bun"
            "deno"
          ];
          state = builtins.elem "pnpm" imp.xdg.state.directories;
        }
        {
          home = false;
          cache = false;
          config = false;
          data = false;
          state = false;
        }
    ))
    (test "evaluates cleanly on macOS with Library paths" (
      assertEq
        {
          assertions = failedAssertions jsDarwin;
          instantiates = isDrv jsDarwin.activationPackage.drvPath;
          inherit (jsDarwin.config.home.sessionVariables) PNPM_HOME BUN_INSTALL;
        }
        {
          assertions = [ ];
          instantiates = true;
          PNPM_HOME = "/Users/cat/Library/pnpm";
          BUN_INSTALL = "/Users/cat/Library/bun";
        }
    ))
  ];

  codex = [
    (test "provides bubblewrap on Linux" (
      assertEq
        {
          assertions = failedAssertions codexLinux;
          enabled = codexLinux.config.programs.codex.enable;
          bubblewrap = builtins.elem "bubblewrap" (map lib.getName codexLinux.config.home.packages);
          instantiates = isDrv codexLinux.activationPackage.drvPath;
        }
        {
          assertions = [ ];
          enabled = true;
          bubblewrap = true;
          instantiates = true;
        }
    ))
    (test "omits bubblewrap on macOS" (
      assertEq
        {
          assertions = failedAssertions codexDarwin;
          enabled = codexDarwin.config.programs.codex.enable;
          bubblewrap = builtins.elem "bubblewrap" (map lib.getName codexDarwin.config.home.packages);
          instantiates = isDrv codexDarwin.activationPackage.drvPath;
        }
        {
          assertions = [ ];
          enabled = true;
          bubblewrap = false;
          instantiates = true;
        }
    ))
  ];

  qwen-code = [
    (test "provides ripgrep and bubblewrap on Linux" (
      let
        names = map lib.getName qwenCodeLinux.config.home.packages;
      in
      assertEq
        {
          assertions = failedAssertions qwenCodeLinux;
          qwen-code = builtins.elem "qwen-code" names;
          ripgrep = builtins.elem "ripgrep" names;
          bubblewrap = builtins.elem "bubblewrap" names;
          instantiates = isDrv qwenCodeLinux.activationPackage.drvPath;
        }
        {
          assertions = [ ];
          qwen-code = true;
          ripgrep = true;
          bubblewrap = true;
          instantiates = true;
        }
    ))
    (test "provides ripgrep and omits bubblewrap on macOS" (
      let
        names = map lib.getName qwenCodeDarwin.config.home.packages;
      in
      assertEq
        {
          assertions = failedAssertions qwenCodeDarwin;
          qwen-code = builtins.elem "qwen-code" names;
          ripgrep = builtins.elem "ripgrep" names;
          bubblewrap = builtins.elem "bubblewrap" names;
          instantiates = isDrv qwenCodeDarwin.activationPackage.drvPath;
        }
        {
          assertions = [ ];
          qwen-code = true;
          ripgrep = true;
          bubblewrap = false;
          instantiates = true;
        }
    ))
  ];

  cursor-cli = [
    (test "provides bubblewrap on Linux" (
      let
        names = map lib.getName cursorCliLinux.config.home.packages;
      in
      assertEq
        {
          assertions = failedAssertions cursorCliLinux;
          cursor-cli = builtins.elem "cursor-cli" names;
          bubblewrap = builtins.elem "bubblewrap" names;
          instantiates = isDrv cursorCliLinux.activationPackage.drvPath;
        }
        {
          assertions = [ ];
          cursor-cli = true;
          bubblewrap = true;
          instantiates = true;
        }
    ))
    (test "omits bubblewrap on macOS" (
      let
        names = map lib.getName cursorCliDarwin.config.home.packages;
      in
      assertEq
        {
          assertions = failedAssertions cursorCliDarwin;
          cursor-cli = builtins.elem "cursor-cli" names;
          bubblewrap = builtins.elem "bubblewrap" names;
          instantiates = isDrv cursorCliDarwin.activationPackage.drvPath;
        }
        {
          assertions = [ ];
          cursor-cli = true;
          bubblewrap = false;
          instantiates = true;
        }
    ))
  ];

  rooms = [
    (test "every room evaluates on Linux" (assertEq (brokenRooms { }) [ ]))
    (test "every room evaluates on macOS" (assertEq (brokenRooms { system = darwinSystem; }) [ ]))
    (test "every room evaluates on Linux without purr" (
      assertEq (brokenRooms { withPurr = false; }) [ ]
    ))
    (test "basis enables the core tools" (
      assertEq (lib.filter
        (
          f:
          !(lib.getAttrFromPath (lib.splitString "." f ++ [ "enable" ])
            (room { } "basis").config.${namespace}
          )
        )
        [
          "cli-apps.dev-kit.git"
          "cli-apps.dev-kit.nix"
          "cli-apps.tool.gh"
          "cli-apps.nix.home-manager"
          "cli-apps.nix.nix-index"
        ]
      ) [ ]
    ))
    (test "desktop.dev is the same on macOS without purr" (
      assertEq devStandalone.activationPackage.drvPath devWithPurr.activationPackage.drvPath
    ))
  ];
}
