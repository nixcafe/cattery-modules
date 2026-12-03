{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    optional
    mkOption
    types
    any
    ;
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.apps.browser;
in
{
  options.${namespace}.apps.browser = with types; {
    enable = lib.mkEnableOption "web browsers";
    needs = mkOption {
      type = listOf (enum [
        "firefox"
        "chromium"
        "chrome"
      ]);
      default = [ "firefox" ];
      description = "Web browsers to install and configure.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    programs = {
      firefox = {
        enable = any (x: x == "firefox") cfg.needs;
        package = pkgs.firefox-devedition;
      };

      chromium = {
        enable = any (x: x == "chromium") cfg.needs;
        package = pkgs.ungoogled-chromium;
        commandLineArgs = [
          "--ozone-platform=wayland"
          "--enable-wayland-ime"
        ];
      };

      # google chrome
      # source code: https://github.com/nix-community/home-manager/blob/master/modules/programs/chromium.nix
      google-chrome = {
        enable = any (x: x == "chrome") cfg.needs;
        commandLineArgs = [
          "--ozone-platform=wayland"
          "--enable-wayland-ime"
        ];
      };
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = optional (any (x: x == "firefox") cfg.needs) ".mozilla";
      xdg.config.directories = builtins.filter (x: x != "") (
        map (
          x:
          if x == "chromium" then
            "chromium"
          else if x == "chrome" then
            "google-chrome"
          else
            ""
        ) cfg.needs
      );
      xdg.cache.directories = builtins.filter (x: x != "") (
        map (
          x:
          if x == "firefox" then
            "mozilla/firefox"
          else if x == "chromium" then
            "chromium"
          else if x == "chrome" then
            "google-chrome"
          else
            ""
        ) cfg.needs
      );
    };

  };

}
