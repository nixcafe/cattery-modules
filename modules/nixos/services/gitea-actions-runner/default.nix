{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    mkOption
    mkEnableOption
    mkPackageOption
    types
    optionals
    concatMapAttrs
    ;

  cfgHostname = config.networking.hostName;
  cfgDocker = config.${namespace}.services.docker;

  cfg = config.${namespace}.services.gitea-actions-runner;
in
{
  options.${namespace}.services.gitea-actions-runner = with types; {
    enable = mkEnableOption "the Gitea Actions runner";
    package = mkPackageOption pkgs "gitea-actions-runner" { };
    url = mkOption {
      type = str;
      example = "https://forge.example.com";
      description = "Default base URL of the Gitea or Forgejo instance for all runner instances.";
    };
    instances = mkOption {
      type = attrsOf (
        submodule (
          { name, config, ... }:
          {
            options = {
              enable = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Whether to enable this Gitea Actions runner instance.";
              };
              name = mkOption {
                type = str;
                default = name;
                description = "Name of the runner, used for registration.";
              };
              url = mkOption {
                type = str;
                default = cfg.url;
                description = "Base URL of the Gitea or Forgejo instance.";
              };
              tokenFile = mkOption {
                type = nullOr (either str path);
                default = "/etc/gitea-runner/env/${config.name}.env";
                description = ''
                  Path to an environment file that sets the `TOKEN` variable to
                  the registration token of the instance.
                '';
              };
              labels = mkOption {
                type = listOf str;
                default = optionals cfgDocker.enable [
                  "ubuntu-latest:docker://gitea/runner-images:ubuntu-latest"
                  "ubuntu-22.04:docker://gitea/runner-images:ubuntu-22.04"
                  "ubuntu-20.04:docker://gitea/runner-images:ubuntu-20.04"
                ];
                description = ''
                  Labels used to map jobs to their runtime environment. Changing
                  these labels requires a new registration token.
                '';
              };
              settings = mkOption {
                type = attrs;
                default = { };
                description = ''
                  Configuration of `act_runner daemon`. See
                  <https://gitea.com/gitea/act_runner/src/branch/main/internal/pkg/config/config.example.yaml>
                  for an example.
                '';
              };
              extraOptions = mkOption {
                type = attrs;
                default = { };
                description = "Additional options merged into `services.gitea-actions-runner.instances.<name>`.";
              };
            };
          }
        )
      );
      default = {
        ${cfgHostname} = { };
      };
      description = "Runner instances, keyed by instance name.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.gitea-actions-runner`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.gitea-actions-runner = lib.mkMerge [
      {
        inherit (cfg) package;
        instances = concatMapAttrs (name: value: {
          ${name} = lib.mkMerge [
            {
              inherit (value)
                enable
                name
                url
                tokenFile
                labels
                settings
                ;
            }
            value.extraOptions
          ];
        }) cfg.instances;
      }
      cfg.extraOptions
    ];
  };
}
