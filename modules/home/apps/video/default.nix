{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.apps.video;
in
{
  options.${namespace}.apps.video = {
    enable = lib.mkEnableOption "video applications";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    home.packages = with pkgs; [
      syncplay # syncs media playback
      vlc # media player
    ];

    programs = {
      # player for things that vlc can't
      mpv.enable = true;

      # recording tool (lol)
      obs-studio.enable = true;
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        data.directories = [
          "vlc"
        ];
        cache.directories = [
          "mpv"
        ];
        config.directories = [
          "Syncplay"
          "vlc"
          "mpv"
          "obs-studio"
        ];
      };
    };
  };

}
