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
      description = ''
        Whether to enable fish. Defaults to `true` when fish is the default user
        shell.
      '';
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.fish = {
      enable = true;

      generateCompletions = true;
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        data.directories = [
          "fish"
        ];
        config.directories = [
          "fish"
        ];
      };
    };
  };

}
