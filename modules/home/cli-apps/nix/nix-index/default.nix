{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.nix.nix-index;
in
{
  options.${namespace}.cli-apps.nix.nix-index = {
    enable = lib.mkEnableOption "nix-index and comma";
  };

  config = lib.mkIf cfg.enable {
    programs = {
      # Suggest packages for unknown commands.
      nix-index.enable = true;
      # Run a command without installing it, for example `, cowsay hello`.
      nix-index-database.comma.enable = true;
    };
  };

}
