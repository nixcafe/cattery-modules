{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.desktop.hyprland.theme.charm-cat.convention;
in
{
  options.${namespace}.desktop.hyprland.theme.charm-cat.convention = {
    enable = lib.mkEnableOption "the charm-cat base Hyprland configuration";
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    home.packages = with pkgs; [
      playerctl
    ];

    ${namespace}.desktop.hyprland = {
      require = [
        "convention.base"
        "convention.bind-operate"
        "convention.monitor"
        "convention.rules"
        "convention.style"
      ];
    };

    xdg.configFile = {
      "hypr/convention" = {
        source = ./lua;
        recursive = true;
      };
    };
  };

}
