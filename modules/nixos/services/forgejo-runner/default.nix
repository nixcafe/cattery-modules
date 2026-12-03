{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkOption
    mkPackageOption
    types
    ;

  cfg = config.${namespace}.services.forgejo-runner;
in
{
  options.${namespace}.services.forgejo-runner = with types; {
    enable = mkEnableOption "the Forgejo Actions runner";
    package = mkPackageOption pkgs "forgejo-runner" { };

    instances = mkOption {
      type = attrsOf (
        submodule (
          { name, ... }:
          {
            options = {
              enable = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Whether to enable this Forgejo runner instance.";
              };

              url = mkOption {
                type = str;
                example = "https://forge.example.com/";
                description = "Base URL of the Forgejo instance.";
              };

              uuid = mkOption {
                type = str;
                example = "c9e50be9-a7c3-4aee-ba35-624c4ff8c519";
                description = ''
                  UUID of the registered runner. When migrating from
                  `services.gitea-actions-runner`, take it from the existing
                  `.runner` file (for example
                  `/var/lib/gitea-runner/${name}/.runner`).
                '';
              };

              labels = mkOption {
                type = listOf str;
                default = [ ];
                example = [
                  "ubuntu-latest:docker://gitea/runner-images:ubuntu-latest"
                  "native:host"
                ];
                description = "Labels used to map jobs to their runtime environment.";
              };

              tokenFile = mkOption {
                type = path;
                default = "/etc/forgejo-runner/${name}.token";
                description = ''
                  Path to a file containing the bare runner token, without a
                  `TOKEN=` prefix. systemd reads it as root through
                  `LoadCredential=`. Defaults to the secret file installed by
                  this module.
                '';
              };

              settings = mkOption {
                type = attrs;
                default = { };
                description = ''
                  Settings merged into
                  {option}`services.forgejo-runner.instances.<name>.settings`.
                '';
              };

              extraOptions = mkOption {
                type = attrs;
                default = { };
                description = "Additional options merged into `services.forgejo-runner.instances.<name>`.";
              };
            };
          }
        )
      );
      default = { };
      description = "Forgejo runner instances, keyed by instance name.";
    };

    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.forgejo-runner`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.forgejo-runner = lib.mkMerge [
      {
        inherit (cfg) package;

        instances = lib.mapAttrs (
          _name: value:
          lib.recursiveUpdate {
            inherit (value) enable;

            settings = lib.recursiveUpdate {
              server.connections.default = {
                inherit (value) url uuid;
              };
              runner.labels = value.labels;
            } value.settings;

            secrets.server.connections.default.token_url = value.tokenFile;
          } value.extraOptions
        ) cfg.instances;
      }
      cfg.extraOptions
    ];
  };
}
