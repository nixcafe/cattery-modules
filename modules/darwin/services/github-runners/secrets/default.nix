{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.services.github-runners;
  managed = lib.filterAttrs (_: runner: runner.enable && runner.tokenFile == null) cfg.instances;
in
{
  config = lib.mkIf (cfg.enable && managed != { }) {
    ${namespace}.secrets = {
      enable = lib.mkDefault true;
      hosts.global.files = lib.mkMerge (
        lib.mapAttrsToList (_: runner: {
          ${runner.secretName} = {
            owner = if runner.user == null then "_github-runner" else runner.user;
            mode = "0400";
          };
        }) managed
      );
    };
  };
}
