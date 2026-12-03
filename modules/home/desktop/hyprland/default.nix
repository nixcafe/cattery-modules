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

  callbackModule = types.submodule (
    { name, config, ... }:
    {
      options = {
        name = mkOption {
          type = types.str;
          default = name;
          description = "Hyprland event name.";
        };
        execs = mkOption {
          type = types.listOf types.str;
          default = [ ];
          example = [ ''"notify-send workspace " .. arg[1]'' ];
          description = ''
            Lua expressions passed to `hl.exec_cmd` when the event fires. Event
            arguments are available as `arg[1]`, `arg[2]` and so on.
          '';
        };
        callbacks = mkOption {
          type = types.listOf types.str;
          default = [ ];
          description = "Lua functions registered for the event.";
        };
        execFunc = mkOption {
          readOnly = true;
          type = types.str;
          description = "Generated Lua function that runs {option}`execs`.";
          default = ''
            function(...)
              local arg = {...}

              ${concatStringsSep "\n  " (map (exec: "hl.exec_cmd(" + exec + ")") config.execs)}
            end'';
        };
      };
    }
  );

  cfg = config.${namespace}.desktop.hyprland;
in
{
  options.${namespace}.desktop.hyprland = {
    enable = lib.mkEnableOption "the Hyprland compositor";
    require = mkOption {
      default = [ ];
      type = types.listOf types.str;
      description = "Lua modules loaded with `require` from the Hyprland configuration.";
    };
    on = mkOption {
      default = { };
      type = types.attrsOf callbackModule;
      description = "Hyprland event callbacks, keyed by event name.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    wayland.windowManager.hyprland = {
      enable = true;
      # Start hyprland-session.target with Hyprland.
      systemd.enable = true;

      extraConfig = ''
        ${concatStringsSep "\n" (map (path: "require(\"" + path + "\")") cfg.require)}
      '';

      settings = {
        on = lib.concatMap (
          f:
          (lib.optionals (f.execs != [ ]) [
            {
              _args = [
                f.name
                (lib.generators.mkLuaInline f.execFunc)
              ];
            }
          ])
          ++ (map (callback: {
            _args = [
              f.name
              (lib.generators.mkLuaInline callback)
            ];
          }) f.callbacks)
        ) (builtins.attrValues cfg.on);
      };
    };
  };

}
