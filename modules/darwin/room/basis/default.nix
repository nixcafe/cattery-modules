{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.basis;
in
{
  options.${namespace}.room.basis = {
    enable = lib.mkEnableOption "the basis room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      # Shared modules
      nix = mkDefaultEnabled;
      cli-apps.openssh = mkDefaultEnabled;
      system.ulimit = {
        enable = mkDefault true;
        openFilesLimit = mkDefault 4096;
      };
    };
  };
}
