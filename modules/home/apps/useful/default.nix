{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.apps.useful;
in
{
  options.${namespace}.apps.useful = {
    enable = lib.mkEnableOption "general desktop applications";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    home.packages = with pkgs; [
      # apps
      filezilla # ftp client
      gparted # disk management
      obsidian # markdown notes
      kdePackages.kleopatra # gpg key management
      libreoffice # office suite
    ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        cache.directories = [
          "filezilla"
        ];
        config.directories = [
          "filezilla"
          "obsidian"
          "libreoffice"
        ];
      };
    };
  };

}
