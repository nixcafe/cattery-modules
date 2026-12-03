{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.sudoTouch;
in
{
  options.${namespace}.system.sudoTouch = {
    enable = lib.mkEnableOption "Touch ID authentication for sudo";
    reattach = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to reattach sudo to the bootstrap session of the user, which
        makes Touch ID work inside tmux and screen.
      '';
    };
    watchIdAuth = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to allow an Apple Watch to authenticate sudo.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Defaults, so direct `sudo_local` definitions still win.
    security.pam.services.sudo_local = {
      touchIdAuth = lib.mkDefault true;
      reattach = lib.mkDefault cfg.reattach;
      watchIdAuth = lib.mkDefault cfg.watchIdAuth;
    };
  };
}
