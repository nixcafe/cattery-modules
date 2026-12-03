{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.getty;
in
{
  options.${namespace}.services.getty = with types; {
    enable = lib.mkEnableOption "getty";
    autologinUser = mkOption {
      type = types.nullOr types.str;
      default = config.${namespace}.user.name;
      description = "User to log in automatically on the console.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.getty`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.getty = lib.mkMerge [
      {
        inherit (cfg) autologinUser;
      }
      cfg.extraOptions
    ];
  };

}
