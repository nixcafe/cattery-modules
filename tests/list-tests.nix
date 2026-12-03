# Every test case as `{ file, group, test }`, with `file` relative to `tests/`.
# Any `test-*.nix` under the given directories is picked up.
{
  lib,
  inputs,
  dirs ? [
    "unit"
    "integration"
  ],
}:
let
  scan =
    dir:
    map (name: "${dir}/${name}") (
      builtins.filter (n: lib.hasPrefix "test-" n && lib.hasSuffix ".nix" n) (
        builtins.attrNames (builtins.readDir (./. + "/${dir}"))
      )
    );

  testsOf =
    file:
    let
      suite = import ./load-suite.nix { inherit lib inputs file; };
    in
    lib.concatMap (
      group: map (test: { inherit file group test; }) (builtins.attrNames suite.${group}.tests)
    ) (builtins.attrNames suite);
in
builtins.concatMap testsOf (builtins.concatMap scan dirs)
