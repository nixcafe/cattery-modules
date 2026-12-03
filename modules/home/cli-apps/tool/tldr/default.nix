{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  pkg = pkgs.tlrc;

  cfg = config.${namespace}.cli-apps.tool.tldr;
in
{
  options.${namespace}.cli-apps.tool.tldr = with types; {
    enable = lib.mkEnableOption "tldr pages through tlrc";
    period = mkOption {
      type = str;
      default = "weekly";
      description = ''
        How often to update the tldr cache, in {manpage}`systemd.time(7)`
        calendar format.
      '';
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkg
    ];

    services.tldr-update = {
      inherit (cfg) period;

      enable = true;
      package = pkg;
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.cache.directories = [ "tlrc" ];
    };
  };

}
