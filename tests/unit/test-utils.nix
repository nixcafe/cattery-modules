# lib.cattery.utils
{
  lib,
  inputs,
  helpers,
  ...
}:
let
  inherit (helpers) assertEq mkSuite test;
  inherit (inputs.self.lib.cattery) utils;

  # The reference implementation `escapeSystemdPath` follows.
  nixosUtils = import (inputs.nixpkgs + "/nixos/lib/utils.nix") {
    inherit lib;
    config = { };
    pkgs = { };
  };

  systemdPaths = [
    "/"
    "/foo//bar/baz/"
    "/mnt/my disk"
    ".hidden/x"
    "/var/lib/a-b"
    "/srv/data.d"
    "/mnt/a:b_c"
  ];
in
mkSuite {
  getRootDomain = [
    (test "keeps the last two labels of a subdomain" (
      assertEq (utils.getRootDomain "www.example.com") "example.com"
    ))
    (test "strips deeply nested subdomains" (
      assertEq (utils.getRootDomain "a.b.c.example.org") "example.org"
    ))
    (test "keeps a two-label domain whole" (assertEq (utils.getRootDomain "example.com") "example.com"))
    (test "returns a single-label hostname as is" (
      assertEq (utils.getRootDomain "localhost") "localhost"
    ))
    (test "has no dead findNixPaths helper" (assertEq (utils ? findNixPaths) false))
  ];

  escapeSystemdPath = [
    (test "root becomes a single dash" (assertEq (utils.escapeSystemdPath "/") "-"))
    (test "trims and collapses slashes" (
      assertEq (utils.escapeSystemdPath "/foo//bar/baz/") "foo-bar-baz"
    ))
    (test "escapes spaces and dashes" (
      assertEq (utils.escapeSystemdPath "/mnt/a-b c") "mnt-a\\x2db\\x20c"
    ))
    (test "escapes a leading dot" (assertEq (utils.escapeSystemdPath ".hidden/x") "\\x2ehidden-x"))
    (test "matches the NixOS implementation" (
      assertEq (map utils.escapeSystemdPath systemdPaths) (map nixosUtils.escapeSystemdPath systemdPaths)
    ))
  ];
}
