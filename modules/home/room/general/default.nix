{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.general;
in
{
  options.${namespace}.room.general = {
    enable = lib.mkEnableOption "the general room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.basis = mkDefaultEnabled;

      cli-apps = {
        shell = {
          atuin = mkDefaultEnabled;
          direnv = mkDefaultEnabled;
          starship = mkDefaultEnabled;
          powershell = mkDefaultEnabled; # Darwin only
        };

        tool = {
          http-utils = mkDefaultEnabled;
          monitoring = mkDefaultEnabled;
          network = mkDefaultEnabled;
          compressor = mkDefaultEnabled;
          useful = {
            enable = mkDefault true;
            commonAliases = mkDefault true;
          };
          tldr = mkDefaultEnabled;
          misc = mkDefaultEnabled;
        };

        file-manager = {
          yazi = mkDefaultEnabled;
        };

        disk = mkDefaultEnabled; # Linux only
        misc = mkDefaultEnabled; # Linux only
      };
    };
  };
}
