{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.docker;
in
{
  options.${namespace}.services.docker = with types; {
    enable = lib.mkEnableOption "Docker";
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `virtualisation.docker`.";
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation.docker = lib.mkMerge [
      {
        enable = true;
        storageDriver = if config.boot.isContainer then null else "btrfs";
      }
      cfg.extraOptions
    ];

    users.users.${config.${namespace}.user.name} = {
      extraGroups = [ "docker" ];
    };
  };

}
