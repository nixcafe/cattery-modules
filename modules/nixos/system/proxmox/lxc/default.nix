{
  config,
  lib,
  namespace,
  modulesPath,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.system.proxmox.lxc;
in
{
  imports = [
    (modulesPath + "/virtualisation/proxmox-lxc.nix")
  ];

  options.${namespace}.system.proxmox.lxc = {
    enable = lib.mkEnableOption "Proxmox LXC support";
    manageNetwork = mkOption {
      type = types.bool;
      default = true;
      description = "Whether to let Proxmox manage the network configuration.";
    };
    manageHostName = mkOption {
      type = types.bool;
      default = true;
      description = "Whether to let Proxmox manage the hostname.";
    };
  };

  config = {
    proxmoxLXC = {
      inherit (cfg) enable manageNetwork manageHostName;
    };

    # The `proxmox-lxc` image inherits `proxmoxLXC.enable = false` from above.
    # Force it on there so image-only hosts can still build the LXC image.
    image.modules.proxmox-lxc = {
      proxmoxLXC.enable = lib.mkIf (!cfg.enable) (lib.mkForce true);
    };
  };

}
