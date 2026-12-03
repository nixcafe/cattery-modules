{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.security.pam;
in
{
  options.${namespace}.security.pam = lib.mkOption {
    type = lib.types.attrs;
    default = { };
    description = "Options assigned to `security.pam`.";
  };

  config = lib.mkIf (cfg != { }) {
    security.pam = cfg;
  };
}
