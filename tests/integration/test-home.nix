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
