{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.desktop.hyprland.theme.caelestia;
in
{
  options.${namespace}.desktop.hyprland.theme.caelestia = {
    enable = lib.mkEnableOption "the Caelestia Hyprland theme";
    settings = mkOption {
      type = types.attrs;
      default = { };
      description = ''
        Settings for the Caelestia shell. See
        <https://github.com/caelestia-dots/shell#configuring>.
      '';
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    ${namespace}.desktop.hyprland = {
      enable = mkDefault true;
      theme.caelestia = {
        convention = mkDefaultEnabled;
        audio = mkDefaultEnabled;
        terminal = mkDefaultEnabled;
        file-manager = mkDefaultEnabled;
        fcitx = mkDefaultEnabled;
        idle = mkDefaultEnabled;
        screenshots = mkDefaultEnabled;
      };
    };
  };
}
