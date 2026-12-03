# Integration suites under `tests/integration`: real NixOS, nix-darwin and
# Home Manager evaluations of the exported modules.
{ pkgs, inputs, ... }:
import ../../tests/check.nix {
  inherit pkgs inputs;
  name = "module-eval";
  dirs = [ "integration" ];
}
