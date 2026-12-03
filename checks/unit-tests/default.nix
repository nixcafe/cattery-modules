# Unit suites under `tests/unit`, evaluated in one pure evaluation.
{ pkgs, inputs, ... }:
import ../../tests/check.nix {
  inherit pkgs inputs;
  name = "unit-tests";
  dirs = [ "unit" ];
}
