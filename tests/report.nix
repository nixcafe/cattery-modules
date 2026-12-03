# Full PASS/FAIL report in a single pure evaluation:
# `{ failedCount, reportText, records }`.
{
  lib,
  inputs,
  dirs ? [
    "unit"
    "integration"
  ],
}:
let
  runner = import ./runner.nix { inherit lib; };
  tests = import ./list-tests.nix { inherit lib inputs dirs; };

  # Each file is evaluated once, however many tests it holds.
  suites = lib.genAttrs (lib.unique (map (t: t.file) tests)) (
    file: import ./load-suite.nix { inherit lib inputs file; }
  );

  recordOf =
    t:
    let
      failures = runner.runTest t.group t.test suites.${t.file}.${t.group}.tests.${t.test};
    in
    t
    // {
      status = if failures == [ ] then "PASS" else "FAIL";
      failure = lib.head (failures ++ [ null ]);
    };

  records = map recordOf tests;
  failedCount = lib.count (r: r.status == "FAIL") records;

  describe =
    r:
    "${r.status}  ${r.file} :: ${r.group} :: ${r.test}"
    + lib.optionalString (r.failure != null) "\n${runner.formatFailure r.failure}";

  summary = "${
    toString (builtins.length records - failedCount)
  } passed, ${toString failedCount} failed, ${toString (builtins.length records)} total";
in
{
  inherit failedCount records;
  reportText = lib.concatMapStringsSep "\n" describe records + "\n\n[summary] ${summary}";
}
