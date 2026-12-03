# Runs the selected tests of one suite file. Prints a JSON list with one
# `{ test, failed, detail }` record per test.
#
# Driven by run-tests.sh, which passes the file and a newline-separated list
# of `group<TAB>test` names.
{
  lib,
  inputs,
  file,
  selected,
}:
let
  runner = import ./runner.nix { inherit lib; };
  suite = import ./load-suite.nix { inherit lib inputs file; };

  run =
    line:
    let
      parts = lib.splitString "\t" line;
      group = builtins.elemAt parts 0;
      test = builtins.elemAt parts 1;
      failures = runner.runTest group test suite.${group}.tests.${test};
    in
    {
      inherit group test;
      failed = failures != [ ];
      detail = lib.concatMapStringsSep "\n" runner.formatFailure failures;
    };
in
builtins.toJSON (map run (lib.filter (l: l != "") (lib.splitString "\n" selected)))
