# Real evaluators over the exported cattery modules plus the assertion helpers
# from `runner.nix`.
#
# Every evaluator imports the exported `default` bundle (cattery modules and
# their third-party modules) unless `bundle` replaces it, and runs in one of
# two modes:
#
# - `withPurr = true` (default): the `specialArgs` purr passes to its hosts and
#   homes (`purr`, `host`, `system`, `inputs`, `namespace`, and `user` for
#   homes).
# - `withPurr = false`: plain consumers without purr. The exported modules
#   still receive `inputs` and `namespace` from purr's module wrapper.
#
# The full NixOS and nix-darwin bundles still need purr, because a few shared
# modules take `purr` without a default. Standalone system tests therefore use
# partial bundles built with `thirdPartyModules`.
{ lib, inputs }:
let
  inherit (inputs) self;

  namespace = "cattery";
  linuxSystem = "x86_64-linux";
  darwinSystem = "aarch64-darwin";

  runner = import ./runner.nix { inherit lib; };

  # The parts of purr's host metadata that modules read.
  mkSystemMeta =
    { host, system }:
    let
      parsed = lib.splitString "-" system;
      isDarwin = lib.hasSuffix "darwin" system;
    in
    {
      name = host;
      inherit host system isDarwin;
      isLinux = !isDarwin;
      arch = builtins.head parsed;
      archFormat = system;
      format = if isDarwin then "darwin" else "linux";
      homes = [ ];
      images = [ ];
      deployable = true;
    };

  systemSpecialArgs =
    { host, system }:
    let
      meta = mkSystemMeta { inherit host system; };
    in
    {
      inherit
        inputs
        namespace
        host
        system
        ;
      purr = {
        inherit meta;
        systemMetas.${host} = meta;
      };
    };

  # Home `specialArgs` as purr passes them. Bridged homes (`user = null`) get
  # the host-wide shape without `user`.
  homeSpecialArgs =
    {
      host,
      system,
      user ? null,
    }:
    let
      systemMeta = mkSystemMeta { inherit host system; };
      withUser = lib.optionalAttrs (user != null) { inherit user; };
    in
    {
      inherit
        inputs
        namespace
        host
        system
        ;
      purr = {
        meta = {
          inherit host system;
          inherit (systemMeta)
            arch
            archFormat
            format
            isDarwin
            isLinux
            ;
        }
        // withUser;
        inherit systemMeta;
        systemMetas.${host} = systemMeta;
        lib = lib.extend (_: _: { ${namespace} = self.lib.${namespace}; });
      };
    }
    // withUser;

  # Unfree and insecure packages stay evaluable, the tests only instantiate.
  nixpkgsConfig = {
    allowUnfree = true;
    allowInsecurePredicate = _: true;
  };

  # Host settings for the cattery user and the Home Manager bridge, which gets
  # the cattery home bundle like a purr host does. Options are probed so that
  # partial bundles without them still evaluate.
  catteryHost =
    {
      user,
      host,
      system,
      withPurr,
    }:
    { options, ... }:
    {
      config = lib.mkMerge [
        (lib.optionalAttrs (options ? ${namespace}.user.name) {
          ${namespace}.user.name = user;
        })
        (lib.optionalAttrs (options ? ${namespace}.home.extraOptions) {
          ${namespace}.home.extraOptions.home.stateVersion = "26.05";
        })
        (lib.optionalAttrs (options ? home-manager.sharedModules) {
          home-manager = {
            sharedModules = [ self.homeModules.default ];
          }
          // lib.optionalAttrs withPurr {
            extraSpecialArgs = homeSpecialArgs { inherit host system; };
          };
        })
      ];
    };

  nixosBase = {
    system.stateVersion = "26.05";
    nixpkgs.config = nixpkgsConfig;
    fileSystems."/" = {
      device = "/dev/disk/by-label/nixos";
      fsType = "ext4";
    };
    boot.loader.grub.devices = [ "nodev" ];
  };

  darwinBase = {
    system.stateVersion = 6;
    nixpkgs.config = nixpkgsConfig;
  };

  /**
    Evaluates a NixOS system (`x86_64-linux` by default) with the exported
    `nixosModules.default` bundle and `modules` on top.
  */
  evalNixos =
    {
      bundle ? [ self.nixosModules.default ],
      modules ? [ ],
      withPurr ? true,
      host ? "cattery-nixos",
      user ? "cat",
      system ? linuxSystem,
    }:
    inputs.nixpkgs.lib.nixosSystem {
      modules =
        bundle
        ++ [
          nixosBase
          (catteryHost {
            inherit
              user
              host
              system
              withPurr
              ;
          })
          {
            nixpkgs.hostPlatform = system;
            networking.hostName = host;
          }
        ]
        ++ modules;
      specialArgs = lib.optionalAttrs withPurr (systemSpecialArgs {
        inherit host system;
      });
    };

  /**
    Evaluates a nix-darwin system (`aarch64-darwin` by default, also from a
    Linux machine) with the exported `darwinModules.default` bundle.
  */
  evalDarwin =
    {
      bundle ? [ self.darwinModules.default ],
      modules ? [ ],
      withPurr ? true,
      host ? "cattery-darwin",
      user ? "cat",
      system ? darwinSystem,
    }:
    inputs.darwin.lib.darwinSystem {
      modules =
        bundle
        ++ [
          darwinBase
          (catteryHost {
            inherit
              user
              host
              system
              withPurr
              ;
          })
          {
            nixpkgs.hostPlatform = system;
            networking.hostName = host;
          }
        ]
        ++ modules;
      specialArgs = lib.optionalAttrs withPurr (systemSpecialArgs {
        inherit host system;
      });
    };

  /**
    Evaluates a standalone Home Manager configuration with the exported
    `homeModules.default` bundle. Works for both `x86_64-linux` and
    `aarch64-darwin`.
  */
  evalHome =
    {
      bundle ? [ self.homeModules.default ],
      modules ? [ ],
      withPurr ? true,
      user ? "cat",
      host ? "cattery-home",
      system ? linuxSystem,
    }:
    inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = nixpkgsConfig;
      };
      modules =
        bundle
        ++ [
          {
            home.stateVersion = "26.05";
            ${namespace}.user.name = user;
          }
        ]
        ++ modules;
      extraSpecialArgs = lib.optionalAttrs withPurr (homeSpecialArgs {
        inherit host system user;
      });
    };

  # The non-cattery modules of a `default` bundle, `kind` being `nixos`,
  # `darwin` or `home`.
  thirdPartyModules =
    kind:
    lib.filter (m: !lib.hasPrefix "purr:cattery:" (m.key or "")) self."${kind}Modules".default.imports;

  # Messages of the failing assertions of an evaluated system or home.
  failedAssertions = cfg: map (a: a.message) (lib.filter (a: !a.assertion) cfg.config.assertions);
in
runner
// {
  inherit
    darwinSystem
    evalDarwin
    evalHome
    evalNixos
    failedAssertions
    linuxSystem
    namespace
    thirdPartyModules
    ;
}
