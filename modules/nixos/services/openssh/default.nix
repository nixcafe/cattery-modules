{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.openssh;
in
{
  options.${namespace}.services.openssh = with types; {
    enable = lib.mkEnableOption "the OpenSSH server";
    settings = mkOption {
      type = attrs;
      default = { };
      description = "Settings assigned to {option}`services.openssh.settings`.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.openssh`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.openssh = lib.mkMerge [
      {
        inherit (cfg) settings;

        enable = true;
      }
      cfg.extraOptions
    ];
  };

}
