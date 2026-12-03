{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.cli-apps.editor.helix;
in
{
  options.${namespace}.cli-apps.editor.helix = with types; {
    enable = lib.mkEnableOption "Helix";
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `programs.helix`.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.helix = lib.mkMerge [
      {
        enable = true;
      }
      cfg.extraOptions
    ];
  };

}
