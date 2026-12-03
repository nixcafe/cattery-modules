{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.automount;
in
{
  options.${namespace}.system.automount = {
    enable = lib.mkEnableOption "automounting of removable media";
  };

  config = lib.mkIf cfg.enable {
    services = {
      devmon.enable = true;
      gvfs.enable = true;
      udisks2.enable = true;
    };
  };

}
