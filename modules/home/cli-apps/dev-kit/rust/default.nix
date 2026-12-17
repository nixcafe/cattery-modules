{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.dev-kit.rust;
in
{
  options.${namespace}.cli-apps.dev-kit.rust = {
    enable = lib.mkEnableOption "the Rust toolchain";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages =
      with pkgs;
      [
        rustup
        sccache
        # GCC has priority 10. Let it provide cc and cpp when installed.
        (lib.setPrio 11 clang)
        cargo-nextest
      ]
      ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ mold ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".rustup"
        ".cargo"
      ];
    };
  };

}
