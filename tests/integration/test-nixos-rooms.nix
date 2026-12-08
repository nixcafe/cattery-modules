# NixOS rooms: each one evaluates and switches on its feature set.
{
  lib,
  helpers,
  ...
}:
let
  inherit (helpers)
    assertEq
    assertFalse
    assertTrue
    evalNixos
    failedAssertions
    mkSuite
    namespace
    test
    ;

  # Evaluates a host with `room.<name>` enabled, `name` being dotted.
  room =
    name: extra:
    evalNixos {
      modules = [
        {
          ${namespace} = lib.recursiveUpdate (lib.setAttrByPath (
            [ "room" ] ++ lib.splitString "." name ++ [ "enable" ]
          ) true) extra;
        }
      ];
    };

  # Dotted cattery feature paths whose `enable` is not true.
  notEnabled =
    host: features:
    lib.filter (
      f: !(lib.getAttrFromPath (lib.splitString "." f ++ [ "enable" ]) host.config.${namespace})
    ) features;

  evaluates = host: [
    (test "has no failing assertions" (assertEq (failedAssertions host) [ ]))
    (test "instantiates the system toplevel" (
      assertTrue (lib.hasSuffix ".drv" host.config.system.build.toplevel.drvPath)
    ))
  ];

  basisFeatures = [
    "cli-apps.mtr"
    "cli-apps.nix.nix-ld"
    "cli-apps.openssh"
    "services.cron"
    "services.openssh"
    "system.locale"
    "system.network"
    "system.time"
    "system.ulimit"
    "nix"
  ];

  desktopFeatures = [
    "room.basis"
    "system.automount"
    "system.fcitx5"
    "system.network.wireless"
    "system.peripherals"
    "system.fonts"
    "desktop.addons.chromium-support"
    "cli-apps.security.fido2"
  ];

  basis = room "basis" { };
  general = room "general" { };
  container = room "container" { };
  serverMini = room "server-mini" { };
  server = room "server" { };
  nas = room "server.nas" { };
  desktopBasis = room "desktop.basis" { };
  desktopGeneral = room "desktop.general" { };
  desktopDev = room "desktop.dev" { };
  desktopGame = room "desktop.game" { };
  desktopWsl = room "desktop.wsl" { };

  userOverride = room "basis" { services.openssh.enable = false; };
  devWithoutShowmethekey = room "desktop.dev" { apps.showmethekey.enable = false; };
in
mkSuite {
  basis = evaluates basis ++ [
    (test "enables the basis features" (assertEq (notEnabled basis basisFeatures) [ ]))
    (test "uses the latest kernel" (assertTrue basis.config.${namespace}.system.boot.kernel.useLatest))
    (test "turns on sshd" (assertTrue basis.config.services.openssh.enable))
    (test "points the beans registry at develop-templates" (
      assertEq basis.config.nix.registry.beans.to {
        type = "github";
        owner = "nixcafe";
        repo = "develop-templates";
      }
    ))
    (test "collects garbage monthly on Linux" (
      assertEq
        {
          inherit (basis.config.nix.gc)
            automatic
            dates
            persistent
            options
            ;
        }
        {
          automatic = true;
          dates = [ "monthly" ];
          persistent = true;
          options = "--delete-older-than 30d";
        }
    ))
    (test "a user setting wins over the room default" (
      assertFalse userOverride.config.${namespace}.services.openssh.enable
    ))
  ];

  general = evaluates general ++ [
    (test "includes the basis room" (assertEq (notEnabled general [ "room.basis" ]) [ ]))
    (test "boots with EFI" (assertEq (notEnabled general [ "system.boot.efi" ]) [ ]))
  ];

  container = evaluates container ++ [
    (test "includes the basis room and ACME" (
      assertEq (notEnabled container [
        "room.basis"
        "services.acme"
      ]) [ ]
    ))
    (test "marks the system as a container" (assertTrue container.config.boot.isContainer))
    (test "stops wpa_supplicant" (assertFalse container.config.systemd.services.wpa_supplicant.enable))
    (test "keeps store optimisation over the container default" (
      assertTrue container.config.nix.optimise.automatic
    ))
  ];

  server-mini = evaluates serverMini ++ [
    (test "includes the basis room and ACME" (
      assertEq (notEnabled serverMini [
        "room.basis"
        "services.acme"
      ]) [ ]
    ))
    (test "leaves cloud-init and the qemu guest off" (
      assertEq (lib.filter (f: f.enable) [
        serverMini.config.${namespace}.services.cloud-init
        serverMini.config.${namespace}.services.qemu-guest
      ]) [ ]
    ))
  ];

  server = evaluates server ++ [
    (test "includes the server-mini room" (assertEq (notEnabled server [ "room.server-mini" ]) [ ]))
  ];

  "server.nas" = [
    (test "has no failing assertions" (assertEq (failedAssertions nas) [ ]))
    (test "instantiates the system toplevel" (
      assertTrue (lib.hasSuffix ".drv" nas.config.system.build.toplevel.drvPath)
    ))
    (test "enables the storage services" (
      assertEq (notEnabled nas [
        "room.server"
        "services.samba"
        "services.avahi"
        "services.samba-wsdd"
        "services.sanoid"
        "services.syncoid"
        "services.beszel"
        "services.nfs"
        "services.target"
      ]) [ ]
    ))
    (test "leaves ZFS and netdata off" (
      assertEq
        [
          nas.config.${namespace}.system.fileSystems.zfs.enable
          nas.config.${namespace}.services.netdata.enable
        ]
        [ false false ]
    ))
    (test "drops the sudo password for wheel" (assertFalse nas.config.security.sudo.wheelNeedsPassword))
  ];

  "desktop.basis" = evaluates desktopBasis ++ [
    (test "enables the desktop features" (assertEq (notEnabled desktopBasis desktopFeatures) [ ]))
  ];

  "desktop.general" = evaluates desktopGeneral ++ [
    (test "includes the desktop basis room" (
      assertEq (notEnabled desktopGeneral [
        "room.desktop.basis"
        "system.boot.efi"
      ]) [ ]
    ))
  ];

  "desktop.dev" = evaluates desktopDev ++ [
    (test "enables the developer features" (
      assertEq (notEnabled desktopDev [
        "room.desktop.general"
        "apps.showmethekey"
        "apps.yubikey"
        "services.docker"
        "services.vscode-server"
        "system.boot.binfmt"
      ]) [ ]
    ))
    (test "lets users disable showmethekey" (
      assertFalse (
        builtins.elem "showmethekey" (
          map lib.getName devWithoutShowmethekey.config.environment.systemPackages
        )
      )
    ))
    (test "adds the user to the docker group" (
      assertTrue (builtins.elem "docker" desktopDev.config.users.users.cat.extraGroups)
    ))
    (test "drops the sudo password for wheel" (
      assertFalse desktopDev.config.security.sudo.wheelNeedsPassword
    ))
  ];

  "desktop.game" = evaluates desktopGame ++ [
    (test "enables Steam" (
      assertEq (notEnabled desktopGame [
        "room.desktop.general"
        "apps.game.steam"
      ]) [ ]
    ))
  ];

  "desktop.wsl" = evaluates desktopWsl ++ [
    (test "enables WSL on top of the desktop basis" (
      assertEq (notEnabled desktopWsl [
        "room.desktop.basis"
        "system.wsl"
      ]) [ ]
    ))
  ];
}
