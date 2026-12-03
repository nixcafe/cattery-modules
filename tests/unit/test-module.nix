# lib.cattery.module
{
  lib,
  inputs,
  helpers,
  ...
}:
let
  inherit (helpers)
    assertAttrNames
    assertEq
    mkSuite
    test
    ;
  inherit (inputs.self.lib.cattery) module;
  inherit (module) mkDefaultEnabled;

  # `enable` as seen by a module system given room-style defaults and user
  # definitions.
  enableWith =
    definitions:
    (lib.evalModules {
      modules = [
        { options.feature.enable = lib.mkEnableOption "feature"; }
      ]
      ++ map (d: { feature = d; }) definitions;
    }).config.feature.enable;
in
mkSuite {
  values = [
    (test "mkDefaultEnabled is a default-priority true" (
      assertEq mkDefaultEnabled { enable = lib.mkDefault true; }
    ))
    (test "exports only mkDefaultEnabled" (assertAttrNames module [ "mkDefaultEnabled" ]))
  ];

  priority = [
    (test "mkDefaultEnabled enables an option" (assertEq (enableWith [ mkDefaultEnabled ]) true))
    (test "a user definition overrides mkDefaultEnabled" (
      assertEq (enableWith [
        mkDefaultEnabled
        { enable = false; }
      ]) false
    ))
  ];
}
