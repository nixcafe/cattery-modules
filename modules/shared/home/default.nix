{
  options,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types mkAliasDefinitions;
in
{
  options.${namespace}.home = with types; {
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Home Manager configuration of the primary user.";
    };
  };

  # Hosts without the Home Manager module still evaluate. There `extraOptions`
  # stays readable but is not forwarded.
  config = lib.optionalAttrs (options ? home-manager) {
    home-manager = {
      users.${config.${namespace}.user.name} = mkAliasDefinitions options.${namespace}.home.extraOptions;
      useUserPackages = lib.mkDefault true;
      useGlobalPkgs = lib.mkDefault true;
    };
  };
}
