# Imports one suite file with the shared test arguments.
{
  lib,
  inputs,
  file,
}:
import (./. + "/${file}") {
  inherit lib inputs;
  helpers = import ./helpers.nix { inherit lib inputs; };
}
