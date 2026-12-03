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
      brew = mkDefaultEnabled;
      system = {
        sudoTouch = mkDefaultEnabled;
        useful = mkDefaultEnabled;

        # Shared modules
        fonts = mkDefaultEnabled;
        ulimit = {
          enable = mkDefault true;
          openFilesLimit = 4096;
        };
      };

      # Shared modules
      nix = mkDefaultEnabled;
      cli-apps = {
        openssh = mkDefaultEnabled;
      };
    };

  };
}
