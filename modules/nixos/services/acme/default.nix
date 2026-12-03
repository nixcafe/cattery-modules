{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    mkOption
    types
    concatMapAttrs
    optional
    ;
  inherit (lib.${namespace}.utils) getRootDomain;
  inherit (config.${namespace}) user;
  inherit (config.${namespace}.services) nginx;

  cfg = config.${namespace}.services.acme;
in
{
  options.${namespace}.services.acme = with types; {
    enable = lib.mkEnableOption "ACME certificate management";
    useRoot = mkOption {
      type = bool;
      default = false;
      description = ''
        Whether to generate certificates as root. This is not recommended. See
        "Using ACME with services demanding root owned certificates" in the
        NixOS manual instead.
      '';
    };
    email = mkOption {
      type = nullOr str;
      default = user.email.address or null;
      description = "Email address for ACME account registration and expiry notices.";
    };
    group = mkOption {
      type = str;
      default = if nginx.enable then "nginx" else "acme";
      description = "Group that owns the certificate directories.";
    };
    dnsProvider = mkOption {
      type = nullOr str;
      default = "cloudflare";
      description = ''
        DNS provider for the DNS-01 challenge. See the `code` field of the providers
        listed at <https://go-acme.github.io/lego/dns/>.
      '';
    };
    postRun = mkOption {
      type = lines;
      default = "";
      description = "Shell commands run after a certificate is issued or renewed.";
    };
    reloadServices = mkOption {
      type = listOf str;
      default = optional nginx.enable "nginx.service";
      description = "systemd services to reload after a certificate is issued or renewed.";
    };
    certs = mkOption {
      type = attrs;
      default = { };
      description = "Certificates merged into {option}`security.acme.certs`, keyed by domain name.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `security.acme`.";
    };
  };

  config = lib.mkIf cfg.enable {
    security.acme = lib.mkMerge [
      {
        inherit (cfg) useRoot;
        defaults = {
          inherit (cfg)
            email
            group
            dnsProvider
            postRun
            reloadServices
            ;
        };
        certs = concatMapAttrs (name: value: {
          ${name} = {
            environmentFile = "/etc/acme/env/${getRootDomain name}.env";
          }
          // value;
        }) cfg.certs;
        acceptTerms = cfg.enable;
      }
      cfg.extraOptions
    ];
  };
}
