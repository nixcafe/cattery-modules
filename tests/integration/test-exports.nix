# Flake outputs and the exported module bundles.
{
  lib,
  inputs,
  helpers,
  ...
}:
let
  inherit (inputs) self;
  inherit (helpers)
    assertAttrNames
    assertEq
    assertFalse
    assertTrue
    evalNixos
    mkSuite
    test
    thirdPartyModules
    ;

  isCatteryKey = key: lib.hasPrefix "purr:cattery:" key;

  categoriesOf = modules: lib.remove "default" (builtins.attrNames modules);

  # The default bundle imports each category export once, by its key.
  bundlesEveryCategory =
    modules:
    assertEq (lib.sort builtins.lessThan (
      lib.filter isCatteryKey (map (m: m.key or "") modules.default.imports)
    )) (lib.sort builtins.lessThan (map (n: modules.${n}.key) (categoriesOf modules)));

  linux = "x86_64-linux";

  disabled = evalNixos {
    modules = [ { disabledModules = [ self.nixosModules.security ]; } ];
  };

  doubled = evalNixos {
    bundle = [
      self.nixosModules.default
      self.nixosModules.default
      self.nixosModules.services
    ];
  };
in
mkSuite {
  flake = [
    (test "exposes the module, lib and tooling outputs" (
      assertEq (lib.filter (n: !(self ? ${n})) [
        "nixosModules"
        "darwinModules"
        "homeModules"
        "lib"
        "checks"
        "devShells"
        "formatter"
      ]) [ ]
    ))
    (test "formats with nixfmt-tree" (assertEq self.formatter.${linux}.pname "nixfmt-tree"))
    (test "defines the git-hooks, unit and module checks" (
      assertAttrNames self.checks.${linux} [
        "git-hooks"
        "module-eval"
        "unit-tests"
      ]
    ))
    (test "has a default dev shell" (assertAttrNames self.devShells.${linux} [ "default" ]))
    (test "does not depend on develop-templates" (assertFalse (inputs ? develop-templates)))
    (test "exposes lib under the cattery namespace" (
      assertAttrNames self.lib.cattery [
        "module"
        "secrets"
        "utils"
      ]
    ))
  ];

  nixosModules = [
    (test "has one export per category plus default" (
      assertAttrNames self.nixosModules [
        "apps"
        "cli-apps"
        "containers"
        "default"
        "desktop"
        "home"
        "nix"
        "room"
        "secrets"
        "security"
        "services"
        "system"
        "user"
      ]
    ))
    (test "default has a stable bundle key" (
      assertEq self.nixosModules.default.key "purr:cattery:bundle:nixos:default"
    ))
    (test "groups have stable keys" (
      assertEq self.nixosModules.services.key "purr:cattery:group:nixos:services"
    ))
    (test "default bundles every category" (bundlesEveryCategory self.nixosModules))
    (test "default carries the eight third-party modules" (
      assertEq (builtins.length (thirdPartyModules "nixos")) 8
    ))
  ];

  darwinModules = [
    (test "has one export per category plus default" (
      assertAttrNames self.darwinModules [
        "apps"
        "brew"
        "cli-apps"
        "default"
        "home"
        "nix"
        "room"
        "secrets"
        "services"
        "system"
        "user"
      ]
    ))
    (test "default has a stable bundle key" (
      assertEq self.darwinModules.default.key "purr:cattery:bundle:darwin:default"
    ))
    (test "default bundles every category" (bundlesEveryCategory self.darwinModules))
    (test "default carries the two third-party modules" (
      assertEq (builtins.length (thirdPartyModules "darwin")) 2
    ))
  ];

  homeModules = [
    (test "has one export per category plus default" (
      assertAttrNames self.homeModules [
        "apps"
        "cli-apps"
        "default"
        "desktop"
        "room"
        "secrets"
        "services"
        "system"
        "user"
      ]
    ))
    (test "default has a stable bundle key" (
      assertEq self.homeModules.default.key "purr:cattery:bundle:home:default"
    ))
    (test "default bundles every category" (bundlesEveryCategory self.homeModules))
    (test "default carries the five third-party modules" (
      assertEq (builtins.length (thirdPartyModules "home")) 5
    ))
  ];

  keys = [
    (test "disabledModules removes a category export" (
      assertFalse (disabled.options.${helpers.namespace} ? security)
    ))
    (test "disabledModules keeps the other categories" (
      assertTrue (disabled.options.${helpers.namespace} ? services)
    ))
    (test "importing exports twice evaluates them once" (
      assertEq doubled.config.${helpers.namespace}.services.openssh.enable false
    ))
  ];
}
