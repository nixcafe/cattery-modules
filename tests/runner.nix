# Test runner and assertion builders.
#
# A test is an `{ expr, expected }` attrset. A suite maps each group name to
# an attrset whose `tests` attribute holds the named tests. Every test runs, and
# a test that throws is reported as a failure instead of aborting the run.
{ lib }:
let
  inherit (builtins) deepSeq tryEval;

  pretty =
    v:
    let
      s = lib.generators.toPretty { } v;
    in
    if builtins.stringLength s > 2000 then builtins.substring 0 2000 s + "..." else s;

  indent = lib.replaceStrings [ "\n" ] [ "\n        " ];

  # A list holding one failure record, or an empty list on success.
  runTest =
    group: testName: t:
    let
      outcome = tryEval (t.expr == t.expected);
    in
    if !outcome.success then
      [
        {
          inherit group testName;
          error = "evaluation threw (re-run with --show-trace)";
        }
      ]
    else if outcome.value then
      [ ]
    else
      [
        {
          inherit group testName;
          inherit (t) expected;
          result = t.expr;
        }
      ];

  formatFailure =
    f:
    if f ? error then
      "      error: ${f.error}"
    else
      "      expected: ${indent (pretty f.expected)}\n      result:   ${indent (pretty f.result)}";

  test = name: t: {
    inherit name;
    value = t;
  };

  # A group is either an attrset of named tests or a list of `test` results.
  mkSuite = lib.mapAttrs (
    group: tests:
    if builtins.isList tests then
      let
        dups = lib.attrNames (
          lib.filterAttrs (_: l: builtins.length l > 1) (builtins.groupBy lib.id (map (t: t.name) tests))
        );
      in
      if dups == [ ] then
        { tests = builtins.listToAttrs tests; }
      else
        throw "duplicate test names in group '${group}': ${lib.concatStringsSep ", " dups}"
    else
      { inherit tests; }
  );

  assertEq = expr: expected: { inherit expr expected; };

  assertTrue = expr: assertEq expr true;

  assertFalse = expr: assertEq expr false;

  assertThrows = expr: assertEq (!(tryEval (deepSeq expr true)).success) true;

  assertHasAttr = path: attrs: assertEq (lib.hasAttrByPath (lib.toList path) attrs) true;

  assertNoAttr = path: attrs: assertEq (lib.hasAttrByPath (lib.toList path) attrs) false;

  assertAttrNames =
    expr: names: assertEq (builtins.attrNames expr) (lib.sort builtins.lessThan names);

  # Compares only the attributes named in `subset`, recursively. Attributes
  # missing from `expr` show up as `<missing>` in the failure report.
  assertSubset =
    expr: subset:
    let
      missing = {
        _missing = "<missing>";
      };
      project =
        pat: val:
        if builtins.isAttrs pat && builtins.isAttrs val then
          builtins.mapAttrs (n: p: if val ? ${n} then project p val.${n} else missing) pat
        else
          val;
    in
    assertEq (project subset expr) subset;
in
{
  inherit
    assertAttrNames
    assertEq
    assertFalse
    assertHasAttr
    assertNoAttr
    assertSubset
    assertThrows
    assertTrue
    formatFailure
    mkSuite
    runTest
    test
    ;
}
