{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.server;
in
{
  options.${namespace}.room.server = {
    enable = lib.mkEnableOption "the headless server room";
  };

  # Leaves out the desktop parts of the basis room: Homebrew, Touch ID for
  # sudo, the Finder defaults and the fonts.
  config = lib.mkIf cfg.enable {
    ${namespace} = {
      services.openssh = mkDefaultEnabled;
      system = {
        power = {
          enable = mkDefault true;
          restartAfterPowerFailure = mkDefault true;
          restartAfterFreeze = mkDefault true;
          sleep = {
            computer = mkDefault "never";
            harddisk = mkDefault "never";
          };
        };

        # Shared modules
        ulimit = {
          enable = mkDefault true;
          openFilesLimit = mkDefault 4096;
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
