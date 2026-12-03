{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.dev-kit.nix;
in
{
  options.${namespace}.cli-apps.dev-kit.nix = {
    enable = lib.mkEnableOption "Nix development tools";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      alejandra
      nixfmt
      nil # nix language server

      nix-tree
    ];
  };

}
