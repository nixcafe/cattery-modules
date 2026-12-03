{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types literalExpression;
  inherit (config.${namespace}.user) settings;

  jsonFormat = pkgs.formats.json { };
  jsonType = jsonFormat.type;

  cfg = config.${namespace}.apps.zed-editor;
in
{
  options.${namespace}.apps.zed-editor = {
    enable = lib.mkEnableOption "the Zed editor";
    package = lib.mkPackageOption pkgs "zed-editor" { nullable = true; };
    extraPackages = mkOption {
      type = with types; listOf package;
      default = [ ];
      example = literalExpression "[ pkgs.nixd ]";
      description = "Extra packages available to Zed.";
    };
    userSettings = mkOption {
      type = jsonType;
      default = settings.zed-editor.userSettings or { };
      description = "User settings written to {file}`settings.json`.";
    };
    userKeymaps = mkOption {
      type = jsonType;
      default = settings.zed-editor.userKeymaps or [ ];
      description = "User keymaps written to {file}`keymap.json`.";
    };
    userTasks = mkOption {
      inherit (jsonFormat) type;
      default = settings.zed-editor.userTasks or [ ];
      example = literalExpression ''
        [
          {
            label = "Format Code";
            command = "nix";
            args = [ "fmt" "$ZED_WORKTREE_ROOT" ];
          }
        ]
      '';
      description = "Tasks written to {file}`tasks.json`. See <https://zed.dev/docs/tasks>.";
    };
    extensions = mkOption {
      type = with types; listOf str;
      default = settings.zed-editor.extensions or [ ];
      description = ''
        Extension IDs to install. See
        <https://github.com/zed-industries/extensions/tree/main/extensions>.
      '';
    };
    mutableUserTasks = mkOption {
      type = types.bool;
      default = true;
      example = false;
      description = "Whether Zed can update {file}`tasks.json`.";
    };
    installRemoteServer = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to link the Zed remote server binary to the location remote Zed
        clients expect. See <https://wiki.nixos.org/wiki/Zed#Remote_Server>.
      '';
    };
    defaultEditor = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to set Zed as {env}`EDITOR`.";
    };
    extraOptions = mkOption {
      type = with types; attrs;
      default = { };
      description = "Additional options merged into `programs.zed-editor`.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.zed-editor = lib.mkMerge [
      {
        inherit (cfg)
          enable
          userSettings
          userKeymaps
          userTasks
          extensions
          installRemoteServer
          extraPackages
          mutableUserTasks
          ;
      }
      cfg.extraOptions
    ];

    home.sessionVariables = lib.mkIf cfg.defaultEditor {
      EDITOR = "zeditor --new --wait";
      VISUAL = "$EDITOR";
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        cache.directories = [
          "zed"
        ];
        data.directories = [
          "zed"
        ];
        config.directories = [
          "zed"
        ];
      };
    };
  };

}
