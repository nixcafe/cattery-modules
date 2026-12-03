{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.cli-apps.editor.vim;
in
{
  options.${namespace}.cli-apps.editor.vim = with types; {
    enable = lib.mkEnableOption "Vim";
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `programs.vim`.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.vim = lib.mkMerge [
      {
        enable = true;
      }
      cfg.extraOptions
    ];
  };

}
