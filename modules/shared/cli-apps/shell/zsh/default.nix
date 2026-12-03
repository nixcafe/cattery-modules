{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (config.${namespace}.user) defaultUserShell;

  cfg = config.${namespace}.cli-apps.shell.zsh;
in
{
  options.${namespace}.cli-apps.shell.zsh = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = defaultUserShell == pkgs.zsh;
      description = "Whether to enable zsh.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Creates /etc/zshrc, which loads the system environment.
    programs.zsh.enable = true;
  };

}
