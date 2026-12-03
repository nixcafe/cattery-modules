{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkOption
    types
    concatStringsSep
    ;

  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.desktop.niri;

  renderBinds =
    binds:
    let
      renderBind =
        key: action:
        if builtins.isString action then
          "${key} { ${action}; }"
        else if builtins.isList action then
          "${key} { ${concatStringsSep "; " action}; }"
        else
          throw "niri bind action must be a string or list of strings";
    in
    concatStringsSep "\n" (map (key: renderBind key binds.${key}) (builtins.attrNames binds));

  renderInclude = paths: concatStringsSep "\n" (map (path: ''include "${path}"'') paths);

  renderSpawn = cmds: concatStringsSep "\n" (map (cmd: ''spawn-at-startup "${cmd}"'') cmds);

  generatedConfig =
    let
      includeSection = renderInclude cfg.include;
      bindsSection =
        if cfg.binds != { } then
          ''
            binds {
            ${renderBinds cfg.binds}
            }
          ''
        else
          "";
      spawnSection = renderSpawn cfg.spawnAtStartup;
    in
    ''
      ${if cfg.configText != "" then cfg.configText else ""}
      ${includeSection}
      ${spawnSection}
      ${bindsSection}
    '';
in
{
  options.${namespace}.desktop.niri = {
    enable = lib.mkEnableOption "the niri compositor";

    configText = mkOption {
      type = types.lines;
      default = "";
      description = ''
        Raw KDL written at the start of {file}`config.kdl`, before the include,
        spawn-at-startup and binds sections.
      '';
    };

    include = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [
        "colors.kdl"
        "binds.kdl"
        "window-rules.kdl"
      ];
      description = ''
        KDL files included at the top level of {file}`config.kdl`, relative to
        {file}`~/.config/niri`. A module can write {file}`niri/<name>.kdl`
        through {option}`xdg.configFile` and add `<name>.kdl` here, like
        `require` in the Hyprland module.
      '';
    };

    binds = mkOption {
      type = types.attrsOf (types.either types.str (types.listOf types.str));
      default = { };
      example = {
        "Mod+Q" = "close-window";
        "Mod+T" = [
          "spawn"
          "kitty"
        ];
      };
      description = ''
        Key bindings rendered into a `binds` block. Each value is one action or
        a list of actions.
      '';
    };

    spawnAtStartup = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [
        "waybar"
        "swaybg -i /path/to/wallpaper"
      ];
      description = "Commands started with `spawn-at-startup`.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    home.packages = [ pkgs.niri ];

    xdg.configFile."niri/config.kdl".text = generatedConfig;
  };
}
