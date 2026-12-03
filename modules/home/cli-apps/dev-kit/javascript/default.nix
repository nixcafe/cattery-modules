{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    any
    mkOption
    types
    optional
    optionalAttrs
    ;
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  pnpmHome =
    if isDarwin then
      "/Users/${config.${namespace}.user.name}/Library/pnpm"
    else
      "$HOME/.local/share/pnpm";

  bunHome =
    if isDarwin then
      "/Users/${config.${namespace}.user.name}/Library/bun"
    else
      "$HOME/.local/share/bun";

  version = "24";
  nodejs = pkgs."nodejs_${version}";
  corepack = pkgs."corepack_${version}";
  cfg = config.${namespace}.cli-apps.dev-kit.javascript;
in
{
  options.${namespace}.cli-apps.dev-kit.javascript = with types; {
    enable = lib.mkEnableOption "JavaScript development tools";
    needs = mkOption {
      type = listOf (enum [
        "pnpm"
        "yarn"
        "bun"
      ]);
      default = [
        "pnpm"
        "bun"
      ];
      description = "Package managers to configure.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home = {
      packages = with pkgs; [
        nodejs
        corepack
        bun
        dprint
      ];
      sessionVariables =
        (optionalAttrs (any (x: x == "pnpm") cfg.needs) {
          PNPM_HOME = pnpmHome;
        })
        // (optionalAttrs (any (x: x == "bun") cfg.needs) {
          BUN_INSTALL = bunHome;
        });
      sessionPath =
        (optional (any (x: x == "pnpm") cfg.needs) "$PNPM_HOME")
        ++ (optional (any (x: x == "bun") cfg.needs) "$BUN_INSTALL/bin");
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [ ".npm" ];
      xdg = {
        cache.directories = [
          "node"
        ]
        ++ (builtins.filter (x: x != "") (
          map (
            x:
            if x == "pnpm" then
              "pnpm"
            else if x == "yarn" then
              "yarn"
            else if x == "bun" then
              ".bun"
            else
              ""
          ) cfg.needs
        ));
        data.directories = builtins.filter (x: x != "") (
          map (
            x:
            if x == "pnpm" then
              "pnpm"
            else if x == "bun" then
              "bun"
            else
              ""
          ) cfg.needs
        );
        state.directories = builtins.filter (x: x != "") (
          map (x: if x == "pnpm" then "pnpm" else "") cfg.needs
        );
      };
    };
  };

}
