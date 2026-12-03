{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (config.${namespace}.user) settings defaultUserShell;

  cfg = config.${namespace}.cli-apps.shell.nushell;
in
{
  options.${namespace}.cli-apps.shell.nushell = with types; {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = defaultUserShell == pkgs.nushell;
      description = ''
        Whether to enable Nushell. Defaults to `true` when Nushell is the
        default user shell.
      '';
    };
    settings = mkOption {
      type = attrs;
      default = settings.nushell.settings or { };
      description = "Settings assigned to {option}`programs.nushell.settings`.";
    };
    extraConfig = mkOption {
      type = lines;
      default = "";
      description = "Extra lines appended to {file}`config.nu`.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.nushell = {
      inherit (cfg) settings extraConfig;

      enable = true;
      environmentVariables = config.home.sessionVariables;
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.config.directories = [ "nushell" ];
    };
  };

}
