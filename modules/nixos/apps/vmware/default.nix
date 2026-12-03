{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.apps.vmware;
in
{
  options.${namespace}.apps.vmware = {
    enable = lib.mkEnableOption "VMware";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation.vmware = {
      guest.enable = true;
      host.enable = true;
    };

    ${namespace} = {
      home.extraOptions = {
        ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
          directories = [
            ".vmware"
          ];
        };
      };

      system.impermanence = lib.mkIf cfg.persistence {
        directories = [
          "/etc/vmware"
        ];
      };
    };
  };

}
