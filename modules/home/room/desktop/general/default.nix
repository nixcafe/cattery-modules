{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.desktop.general;
in
{
  options.${namespace}.room.desktop.general = {
    enable = lib.mkEnableOption "the desktop general room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.desktop.basis = mkDefaultEnabled;

      apps = {
        wezterm = mkDefaultEnabled;
        vscode = mkDefaultEnabled;
        zed-editor = {
          enable = mkDefault true;
          defaultEditor = mkDefault true;
        };
        browser = mkDefaultEnabled; # Linux only
      };
    };
  };
}
