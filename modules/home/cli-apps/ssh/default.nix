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
  cfg = config.${namespace}.cli-apps.ssh;
  cfgSecrets = cfg.secrets;
in
{
  options.${namespace}.cli-apps.ssh = with types; {
    enable = lib.mkEnableOption "the OpenSSH client";
    includeNames = mkOption {
      default = [ ];
      type = listOf str;
      description = ''
        Names of SSH secrets to include through the `Include` directive. An
        empty list includes all of them.
      '';
    };
    includes = mkOption {
      default = [ ];
      type = listOf str;
      description = ''
        Globs of extra SSH configuration files to include through the `Include`
        directive. See {manpage}`ssh_config(5)`.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    programs.ssh =
      let
        includeFiles = map (name: cfgSecrets.files.${name}.target) (
          builtins.filter (n: cfg.includeNames == [ ] || builtins.elem n cfg.includeNames) (
            builtins.attrNames cfgSecrets.files
          )
        );
        includes = includeFiles ++ cfg.includes;
      in
      {
        inherit includes;

        enable = true;
        enableDefaultConfig = false;
      };
  };

}
