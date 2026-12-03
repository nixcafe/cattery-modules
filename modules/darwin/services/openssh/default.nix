{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.services.openssh;
in
{
  options.${namespace}.services.openssh = {
    enable = lib.mkEnableOption "the OpenSSH server";
    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = ''
        Extra configuration text loaded in {file}`sshd_config`.
        See {manpage}`sshd_config(5)` for help.
      '';
    };
    extraOptions = lib.mkOption {
      type = lib.types.attrs;
      default = { };
      description = "Additional options merged into `services.openssh`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.openssh = lib.mkMerge [
      {
        inherit (cfg) extraConfig;

        enable = lib.mkDefault true;
      }
      cfg.extraOptions
    ];
  };
}
