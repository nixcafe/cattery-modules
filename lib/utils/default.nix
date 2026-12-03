{ lib, ... }:
let
  inherit (lib)
    splitString
    sublist
    concatStringsSep
    removePrefix
    removeSuffix
    hasPrefix
    stringToCharacters
    replaceStrings
    ;

  inherit (lib.strings) escapeC normalizePath;
in
{
  # The last two labels of a domain. Single-label names are returned as is.
  getRootDomain =
    domain:
    let
      names = splitString "." domain;
      length = builtins.length names;
    in
    if length < 2 then domain else concatStringsSep "." (sublist (length - 2) 2 names);

  # Escape a path following the rules in systemd.unit(5), for example
  # "/foo//bar/baz/" becomes "foo-bar-baz". Copied from nixpkgs
  # `nixos/lib/utils.nix`.
  escapeSystemdPath =
    s:
    let
      replacePrefix =
        p: r: s:
        (if (hasPrefix p s) then r + (removePrefix p s) else s);
      trim = s: removeSuffix "/" (removePrefix "/" s);
      normalizedPath = normalizePath s;
    in
    replaceStrings [ "/" ] [ "-" ] (
      replacePrefix "." (escapeC [ "." ] ".") (
        escapeC (stringToCharacters " !\"#$%&'()*+,;<=>=@[\\]^`{|}~-") (
          if normalizedPath == "/" then normalizedPath else trim normalizedPath
        )
      )
    );
}
