{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  inherit (config.${namespace}) user;

  cfg = config.${namespace}.desktop.plasma;
in
{
  options.${namespace}.desktop.plasma = with types; {
    enable = lib.mkEnableOption "the KDE Plasma configuration";
    settings = mkOption {
      type = attrs;
      default = user.settings.desktop.plasma or { };
      description = ''
        Options merged into `programs.plasma`. See
        <https://nix-community.github.io/plasma-manager/options.xhtml>.
      '';
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    programs.plasma = lib.mkMerge [
      { enable = true; }
      cfg.settings
    ];
  };
}
