{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.basis;
in
{
  options.${namespace}.room.basis = {
    enable = lib.mkEnableOption "the basis room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      cli-apps = {
        dev-kit = {
          git = mkDefaultEnabled;
          nix = mkDefaultEnabled;
        };

        tool = {
          gh = mkDefaultEnabled;
        };

        nix = {
          home-manager = mkDefaultEnabled;
          nix-index = mkDefaultEnabled;
        };
      };
    };
  };
}
