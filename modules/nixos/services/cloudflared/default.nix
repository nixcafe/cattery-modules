{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types concatMapAttrs;

  cfg = config.${namespace}.services.cloudflared;
in
{
  options.${namespace}.services.cloudflared = with types; {
    enable = lib.mkEnableOption "cloudflared";
    tunnels = mkOption {
      type = attrs;
      default = { };
      description = ''
        Cloudflare tunnels merged into {option}`services.cloudflared.tunnels`,
        keyed by tunnel name. Each tunnel uses the credentials file
        {file}`/etc/cloudflared/credentials/<name>.json` by default.
      '';
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.cloudflared`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.cloudflared = lib.mkMerge [
      {
        inherit (cfg) enable;
        tunnels = concatMapAttrs (name: tunnel: {
          ${name} = {
            credentialsFile = "/etc/cloudflared/credentials/${name}.json";
          }
          // tunnel;
        }) cfg.tunnels;
      }
      cfg.extraOptions
    ];
  };
}
