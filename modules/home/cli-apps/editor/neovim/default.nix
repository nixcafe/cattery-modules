{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.cli-apps.editor.neovim;
in
{
  options.${namespace}.cli-apps.editor.neovim = with types; {
    enable = lib.mkEnableOption "Neovim";
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `programs.neovim`.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.neovim = lib.mkMerge [
      {
        enable = true;
      }
      cfg.extraOptions
    ];
  };

}
