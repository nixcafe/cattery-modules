{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.security.gnupg;
in
{
  options.${namespace}.cli-apps.security.gnupg = {
    enable = lib.mkEnableOption "GnuPG";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      gpgme
    ];

    programs.gpg = {
      enable = true;
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        {
          directory = ".gnupg";
          mode = "0700";
        }
      ];
    };
  };

}
