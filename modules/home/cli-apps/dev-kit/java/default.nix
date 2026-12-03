{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    mkOption
    types
    optional
    ;

  cfg = config.${namespace}.cli-apps.dev-kit.java;
in
{
  options.${namespace}.cli-apps.dev-kit.java = with types; {
    enable = lib.mkEnableOption "Java development tools";
    jdk = mkOption {
      type = package;
      default = pkgs.graalvmPackages.graalvm-ce;
      description = "JDK used by Java, Gradle and Maven.";
    };
    maven.enable = lib.mkEnableOption "Maven";
    gradle = {
      enable = lib.mkEnableOption "Gradle";
      home = mkOption {
        type = str;
        default = ".gradle";
        description = "Gradle user home, relative to the home directory.";
      };
      initScripts = mkOption {
        type = attrs;
        default = { };
        description = "Init scripts assigned to {option}`programs.gradle.initScripts`.";
      };
      settings = mkOption {
        type = attrs;
        default = { };
        description = "Settings assigned to {option}`programs.gradle.settings`.";
      };
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs = {
      java = {
        enable = true;
        package = cfg.jdk;
      };
      gradle = {
        inherit (cfg.gradle)
          enable
          home
          initScripts
          settings
          ;

        package = pkgs.gradle.override { java = cfg.jdk; };
      };
    };

    home.packages = optional cfg.maven.enable (pkgs.maven.override { jdk_headless = cfg.jdk; });

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".java"
      ]
      ++ optional cfg.gradle.enable cfg.gradle.home
      ++ optional cfg.maven.enable ".m2";
    };
  };

}
