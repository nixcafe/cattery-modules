{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  cfg = config.${namespace}.cli-apps.tool.qwen-code;
in
{
  options.${namespace}.cli-apps.tool.qwen-code = {
    enable = lib.mkEnableOption "Qwen Code";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.qwen-code
      pkgs.ripgrep
    ]
    ++ lib.optionals isLinux [ pkgs.bubblewrap ];

    # Qwen Code keeps global settings, projects, memories, and hooks in ~/.qwen.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".qwen"
      ];
    };
  };
}
