{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.video.youtube;
in
{
  options.${namespace}.cli-apps.video.youtube = {
    enable = lib.mkEnableOption "yt-dlp";
  };

  config = lib.mkIf cfg.enable {
    programs.yt-dlp = {
      enable = true;
    };
  };

}
