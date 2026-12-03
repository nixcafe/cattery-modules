{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (config.${namespace}.user) defaultUserShell;

  cfg = config.${namespace}.cli-apps.shell.fish;
in
{
  options.${namespace}.cli-apps.shell.fish = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = defaultUserShell == pkgs.fish;
      description = "Whether to enable fish.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.fish.enable = true;
  };

}
