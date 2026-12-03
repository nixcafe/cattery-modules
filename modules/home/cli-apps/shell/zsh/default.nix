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
      description = "Whether to enable zsh. Defaults to `true` when zsh is the default user shell.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.zsh = {
      enable = true;

      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
    };
  };

}
