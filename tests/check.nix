# Flake check derivation over `report.nix`: writes the report to `$out` and
# fails when any test fails.
{
  pkgs,
  inputs,
  name,
  dirs,
}:
let
  report = import ./report.nix {
    inherit inputs dirs;
    inherit (inputs.nixpkgs) lib;
  };
in
pkgs.runCommand name
  {
    failedCount = toString report.failedCount;
    passAsFile = [ "reportText" ];
    inherit (report) reportText;
  }
  ''
    cat "$reportTextPath" > "$out"
    if [ "$failedCount" != "0" ]; then
      echo "${name} FAILED: $failedCount failure(s)" >&2
      cat "$reportTextPath" >&2
      exit 1
    fi
  ''
