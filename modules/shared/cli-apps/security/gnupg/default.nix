{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    types
    mkOption
    ;

  cfg = config.${namespace}.cli-apps.security.gnupg;
in
{
  options.${namespace}.cli-apps.security.gnupg = {
    agent = {
      enable = lib.mkEnableOption "the GnuPG agent";
      enableSSHSupport = lib.mkEnableOption "SSH support in the GnuPG agent";
      extraOptions = mkOption {
        type = types.attrs;
        default = { };
        description = "Additional options merged into `programs.gnupg.agent`.";
      };
    };
  };

  config = lib.mkIf cfg.agent.enable {
    programs.gnupg.agent = lib.mkMerge [
      {
        inherit (cfg.agent)
          enable
          enableSSHSupport
          ;
      }
      cfg.agent.extraOptions
    ];
  };

}
