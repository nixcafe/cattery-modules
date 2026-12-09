{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    optional
    optionalAttrs
    types
    ;
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  cfg = config.${namespace}.cli-apps.dev-kit.javascript;

  hasNeed = name: builtins.elem name cfg.needs;
  hasPnpm = hasNeed "pnpm";
  hasYarn = hasNeed "yarn";
  hasBun = hasNeed "bun";
  hasDeno = hasNeed "deno";
  hasNi = hasNeed "ni";

  pnpmHome =
    if isDarwin then "${config.home.homeDirectory}/Library/pnpm" else "$HOME/.local/share/pnpm";

  bunHome = if isDarwin then "${config.home.homeDirectory}/Library/bun" else "$HOME/.local/share/bun";

  denoHome =
    if isDarwin then "${config.home.homeDirectory}/Library/deno" else "$HOME/.local/share/deno";
in
{
  options.${namespace}.cli-apps.dev-kit.javascript = {
    enable = mkEnableOption "JavaScript development tools";

    nodejs = mkOption {
      type = types.package;
      default = pkgs.nodejs_latest;
      description = "Node.js package to install.";
    };

    needs = mkOption {
      type = types.listOf (
        types.enum [
          "pnpm"
          "yarn"
          "bun"
          "deno"
          "ni"
        ]
      );
      default = [
        "pnpm"
        "yarn"
        "bun"
      ];
      description = "JavaScript package managers and tools to install.";
    };

    dprint = mkOption {
      type = types.bool;
      default = true;
      description = "Whether to install dprint.";
    };

    persistence = mkOption {
      type = types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = mkIf cfg.enable {
    home = {
      packages = [
        cfg.nodejs
      ]
      ++ optional hasPnpm pkgs.pnpm
      ++ optional hasYarn pkgs.yarn-berry
      ++ optional hasBun pkgs.bun
      ++ optional hasDeno pkgs.deno
      ++ optional hasNi pkgs.ni
      ++ optional cfg.dprint pkgs.dprint;

      sessionVariables =
        optionalAttrs hasPnpm {
          PNPM_HOME = pnpmHome;
        }
        // optionalAttrs hasBun {
          BUN_INSTALL = bunHome;
        }
        // optionalAttrs hasDeno {
          DENO_INSTALL_ROOT = denoHome;
        };

      sessionPath =
        optional hasPnpm "$PNPM_HOME/bin"
        ++ optional hasBun "$BUN_INSTALL/bin"
        ++ optional hasDeno "$DENO_INSTALL_ROOT/bin";
    };

    ${namespace}.system.impermanence = mkIf cfg.persistence {
      directories = [ ".npm" ] ++ optional (hasYarn && !config.xdg.enable) ".yarn";
      xdg = {
        cache.directories =
          optional hasPnpm "pnpm" ++ optional hasDeno "deno" ++ optional cfg.dprint "dprint";
        config.directories = optional hasPnpm "pnpm" ++ optional cfg.dprint "dprint";
        data.directories =
          optional hasPnpm "pnpm"
          ++ optional (hasYarn && config.xdg.enable) "yarn"
          ++ optional hasBun "bun"
          ++ optional hasDeno "deno";
        state.directories = optional hasPnpm "pnpm";
      };
    };
  };
}
