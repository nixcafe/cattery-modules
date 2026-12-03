# Public option description coverage across NixOS, nix-darwin and Home Manager.
{
  lib,
  helpers,
  ...
}:
let
  inherit (helpers)
    assertEq
    evalDarwin
    evalHome
    evalNixos
    mkSuite
    namespace
    test
    ;

  hasDescription =
    opt:
    let
      desc = opt.description or null;
    in
    if desc == null then
      false
    else if builtins.isString desc then
      lib.trim desc != ""
    else if builtins.isAttrs desc && desc ? text && builtins.isString desc.text then
      lib.trim desc.text != ""
    else
      true;

  # Recursively collects paths of public options missing a description,
  # descending into submodule options via `type.getSubOptions`.
  missingDescriptions =
    prefix: attrs:
    lib.concatLists (
      lib.mapAttrsToList (
        name: opt:
        if name == "_freeformOptions" then
          [ ]
        else if lib.isOption opt then
          if (opt.internal or false) || (opt.visible or true) == false then
            [ ]
          else
            let
              path = "${prefix}.${name}";
              selfMissing = lib.optional (!hasDescription opt) path;
              sub = builtins.tryEval (opt.type.getSubOptions (lib.splitString "." path));
              subMissing =
                if sub.success && builtins.isAttrs sub.value && sub.value != { } then
                  missingDescriptions path sub.value
                else
                  [ ];
            in
            selfMissing ++ subMissing
        else if builtins.isAttrs opt then
          missingDescriptions "${prefix}.${name}" opt
        else
          [ ]
      ) attrs
    );

  nixos = evalNixos { };
  darwin = evalDarwin { };
  home = evalHome { };
in
mkSuite {
  descriptions = [
    (test "every public NixOS option has a description" (
      assertEq (missingDescriptions namespace nixos.options.${namespace}) [ ]
    ))
    (test "every public nix-darwin option has a description" (
      assertEq (missingDescriptions namespace darwin.options.${namespace}) [ ]
    ))
    (test "every public Home Manager option has a description" (
      assertEq (missingDescriptions namespace home.options.${namespace}) [ ]
    ))
  ];
}
