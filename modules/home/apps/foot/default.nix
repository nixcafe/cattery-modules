{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (config.${namespace}.user) settings;

  cfg = config.${namespace}.apps.foot;
in
{
  options.${namespace}.apps.foot = with types; {
    enable = lib.mkEnableOption "the foot terminal";
    settings = mkOption {
      type = attrs;
      default = settings.foot.settings or { };
      description = "Settings assigned to {option}`programs.foot.settings`.";
    };
  };

  config = lib.mkIf (cfg.enable && pkgs.stdenv.hostPlatform.isLinux) {
    programs.foot = {
      inherit (cfg) settings;
      enable = true;
    };
  };

}
