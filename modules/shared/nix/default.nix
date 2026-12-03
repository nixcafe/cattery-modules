{
  config,
  lib,
  namespace,
  purr,
  ...
}:
let
  inherit (purr.meta) isLinux isDarwin;

  cfg = config.${namespace}.nix;
in
{
  options.${namespace}.nix = {
    enable = lib.mkEnableOption "the Nix configuration";
  };

  config = lib.mkIf cfg.enable {
    nix = {
      # Above the `mkDefault false` of the NixOS container profile, below plain definitions.
      optimise.automatic = lib.mkOverride 900 true;
      registry = {
        # Usage: `nix flake init -t beans#<name>`
        beans.to = {
          type = "github";
          owner = "nixcafe";
          repo = "develop-templates";
        };
      };
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
      };
      gc = {
        automatic = true;
        options = "--delete-older-than 30d";
      }
      // (lib.optionalAttrs isLinux {
        persistent = true;
        dates = "monthly";
        randomizedDelaySec = "45min";
      })
      // (lib.optionalAttrs isDarwin {
        interval = {
          Weekday = 1;
          Hour = 4;
          Minute = 0;
        };
      });
    };
  };

}
