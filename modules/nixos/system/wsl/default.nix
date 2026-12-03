{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (config.${namespace}.system.boot) binfmt;

  cfg = config.${namespace}.system.wsl;
in
{
  options.${namespace}.system.wsl = {
    enable = lib.mkEnableOption "WSL support";
  };

  config = lib.mkIf cfg.enable {
    wsl = {
      enable = true;
      defaultUser = "${config.${namespace}.user.name}";
      useWindowsDriver = true;
      interop.register = binfmt.enable;
    };
  };

}
