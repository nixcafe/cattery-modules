# A NixOS host with the default bundle and no feature enabled, with and
# without purr.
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
    evalNixos
    failedAssertions
    mkSuite
    namespace
    test
    thirdPartyModules
    ;

  plain = evalNixos { };
  cfg = plain.config;

  configured = evalNixos {
    modules = [
      {
        ${namespace} = {
          user.settings = {
            realName = "Cat";
            email.address = "cat@example.com";
            authorizedKeys.keys = [ "ssh-ed25519 AAAA cat" ];
            defaultUserShell = "bash";
          };
          home.extraOptions.home.sessionVariables.CATTERY = "1";
        };
      }
    ];
  };

  root = evalNixos { user = "root"; };

  secretPassword = evalNixos {
    modules = [
      {
        ${namespace} = {
          secrets.enable = true;
          services.openssh.enable = true;
          user.useSecretPasswordFile = true;
        };
      }
    ];
  };

  # The cattery modules that evaluate without purr, with the third-party
  # modules of the default bundle.
  standaloneBundle = thirdPartyModules "nixos" ++ [
    self.nixosModules.containers
    self.nixosModules.secrets
    self.nixosModules.security
  ];

  partial =
    withPurr:
    evalNixos {
      inherit withPurr;
      bundle = standaloneBundle;
      modules = [
        {
          ${namespace}.secrets = {
            secretsPath = "/secrets";
            hosts.global.files.token = { };
          };
        }
      ];
    };

  standalone = partial false;
  withPurr = partial true;
in
mkSuite {
  evaluation = [
    (test "has no failing assertions" (assertEq (failedAssertions plain) [ ]))
    (test "has no warnings" (assertEq cfg.warnings [ ]))
    (test "instantiates the system toplevel" (
      assertTrue (lib.hasSuffix ".drv" cfg.system.build.toplevel.drvPath)
    ))
    (test "uses the host name" (assertEq cfg.networking.hostName "cattery-nixos"))
  ];

  defaults = [
    (test "enables no cattery feature" (
      assertEq (lib.filter (path: lib.getAttrFromPath path cfg.${namespace}) [
        [
          "nix"
          "enable"
        ]
        [
          "secrets"
          "enable"
        ]
        [
          "room"
          "basis"
          "enable"
        ]
        [
          "services"
          "openssh"
          "enable"
        ]
        [
          "system"
          "locale"
          "enable"
        ]
      ]) [ ]
    ))
    (test "leaves sshd off" (assertFalse cfg.services.openssh.enable))
    (test "keeps users mutable" (assertTrue cfg.users.mutableUsers))
  ];

  user = [
    (test "creates a normal wheel user" (
      assertSubset cfg.users.users.cat {
        isNormalUser = true;
        uid = 1000;
        group = "users";
        home = "/home/cat";
        extraGroups = [ "wheel" ];
      }
    ))
    (test "exposes read-only account facts" (
      assertSubset cfg.${namespace}.user {
        name = "cat";
        home = "/home/cat";
        uid = 1000;
        gid = cfg.users.groups.users.gid;
      }
    ))
    (test "derives fields from settings" (
      assertSubset configured.config.${namespace}.user {
        realName = "Cat";
        email = {
          address = "cat@example.com";
          userName = "cat@example.com";
        };
      }
    ))
    (test "installs authorized keys" (
      assertEq configured.config.users.users.cat.openssh.authorizedKeys.keys [ "ssh-ed25519 AAAA cat" ]
    ))
    (test "sets the default shell from settings" (
      assertEq configured.config.users.defaultUserShell.pname "bash-interactive"
    ))
    (test "keeps root a system user" (assertFalse root.config.users.users.root.isNormalUser))
    (test "uses /root as the root home" (assertEq root.config.${namespace}.user.home "/root"))
  ];

  secretPassword = [
    (test "has no failing assertions" (assertEq (failedAssertions secretPassword) [ ]))
    (test "reads the password from the decrypted shadow secret" (
      assertEq secretPassword.config.users.users.cat.hashedPasswordFile "/run/agenix/hosts/cattery-nixos/global/shadow/cat"
    ))
    (test "makes users immutable" (assertFalse secretPassword.config.users.mutableUsers))
    (test "registers the shadow secret with agenix" (
      assertSubset secretPassword.config.age.secrets."hosts/cattery-nixos/global/shadow/cat" {
        file = "/home/cat/agenix/hosts/cattery-nixos/global/shadow/cat.age";
        mode = "0440";
        owner = "root";
      }
    ))
  ];

  homeManager = [
    (test "uses global pkgs and user packages" (
      assertSubset cfg.home-manager {
        useGlobalPkgs = true;
        useUserPackages = true;
      }
    ))
    (test "injects the user into the bridged home" (
      assertSubset cfg.home-manager.users.cat.home {
        username = "cat";
        homeDirectory = "/home/cat";
      }
    ))
    (test "forwards home.extraOptions" (
      assertEq configured.config.home-manager.users.cat.home.sessionVariables.CATTERY "1"
    ))
    (test "injects the root home directory" (
      assertEq root.config.home-manager.users.root.home.homeDirectory "/root"
    ))
  ];

  standalone = [
    (test "evaluates partial bundles without purr" (assertEq (failedAssertions standalone) [ ]))
    (test "declares only the imported categories" (
      assertEq (builtins.attrNames standalone.options.${namespace}) [
        "containers"
        "secrets"
        "security"
      ]
    ))
    (test "falls back to localhost for host secrets" (
      assertSubset standalone.config.${namespace}.secrets.hosts.global.files.token {
        secretName = "hosts/localhost/global/token";
        file = "/secrets/hosts/localhost/global/token.age";
      }
    ))
    (test "uses the purr host name for host secrets" (
      assertSubset withPurr.config.${namespace}.secrets.hosts.global.files.token {
        secretName = "hosts/cattery-nixos/global/token";
        file = "/secrets/hosts/cattery-nixos/global/token.age";
      }
    ))
    (test "instantiates the same system with and without purr" (
      assertEq standalone.config.system.build.toplevel.drvPath withPurr.config.system.build.toplevel.drvPath
    ))
  ];
}
