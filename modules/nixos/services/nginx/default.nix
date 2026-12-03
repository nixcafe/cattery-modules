{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.nginx;
in
{
  options.${namespace}.services.nginx = {
    enable = lib.mkEnableOption "nginx";
    httpSubConfigPath = mkOption {
      type = types.str;
      default = "/etc/nginx/conf.d/*.conf";
      description = "Glob of configuration files included at the start of the http block.";
    };
    commonHttpConfig = mkOption {
      type = types.lines;
      default = "";
      description = "Lines prepended to the http block.";
    };
    httpConfig = mkOption {
      type = types.lines;
      default = "";
      description = "Configuration of the http block, assigned to {option}`services.nginx.httpConfig`.";
    };
    appendHttpConfig = mkOption {
      type = types.lines;
      default = "";
      description = "Lines appended to the end of the http block.";
    };
    virtualHosts = mkOption {
      type = types.attrs;
      default = { };
      description = "Virtual hosts assigned to {option}`services.nginx.virtualHosts`.";
    };
    preStart = mkOption {
      type = types.lines;
      default = "";
      description = "Shell commands run before nginx starts.";
    };
    extraOptions = mkOption {
      type = types.attrs;
      default = { };
      description = "Additional options merged into `services.nginx`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.nginx = lib.mkMerge [
      {
        inherit (cfg)
          enable
          preStart
          httpConfig
          appendHttpConfig
          virtualHosts
          ;
        commonHttpConfig = lib.mkBefore (
          ''
            include ${cfg.httpSubConfigPath};
          ''
          + cfg.commonHttpConfig
        );
      }
      cfg.extraOptions
    ];
  };
}
