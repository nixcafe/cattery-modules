{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.gpu.amd;
in
{
  options.${namespace}.system.gpu.amd = {
    enable = lib.mkEnableOption "AMD GPU support";
  };

  config = lib.mkIf cfg.enable {
    # Load the amdgpu driver in the initrd
    boot.initrd.kernelModules = [ "amdgpu" ];
  };

}
