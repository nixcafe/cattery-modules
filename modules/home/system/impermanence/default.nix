{
  pkgs,
  config,
  lib,
  namespace,
  options,
  ...
}:
let
  inherit (lib)
    mkDefault
    mkOption
    types
    optionals
    optionalAttrs
    removePrefix
    ;
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  getAbsolutePath =
    attrName: prefix: list:
    map (
      x:
      if builtins.isString x then
        "${prefix}/${x}"
      else if builtins.isAttrs x && builtins.isString x.${attrName} or null then
        x // { ${attrName} = "${prefix}/${x.${attrName}}"; }
      else
        x
    ) list;
  getFilePath = getAbsolutePath "file";
  getDirectoryPath = getAbsolutePath "directory";

  xdg =
    let
      getDirectory = removePrefix "${config.home.homeDirectory}/";
      # xdg-user-dirs 0.20 added Projects. Keep every user directory optional so
      # `xdg.userDirs.projects = null` does not break persistence evaluation.
      getUserDir =
        name:
        let
          path = config.xdg.userDirs.${name} or null;
        in
        if path == null then null else getDirectory path;
      cacheHome = getDirectory config.xdg.cacheHome;
      configHome = getDirectory config.xdg.configHome;
      dataHome = getDirectory config.xdg.dataHome;
      stateHome = getDirectory config.xdg.stateHome;
    in
    {
      userDirs = optionals (cfg.xdg.userDirs.enable && cfg.xdg.userDirs.full) (
        builtins.filter (x: x != null) [
          (getUserDir "desktop")
          (getUserDir "documents")
          (getUserDir "download")
          (getUserDir "music")
          (getUserDir "pictures")
          (getUserDir "projects")
          (getUserDir "publicShare")
          (getUserDir "templates")
          (getUserDir "videos")
        ]
      );
      cache = {
        directories = optionals cfg.xdg.cache.enable (
          if cfg.xdg.cache.full then [ cacheHome ] else getDirectoryPath cacheHome cfg.xdg.cache.directories
        );
        files = optionals (cfg.xdg.cache.enable && !cfg.xdg.cache.full) (
          getFilePath cacheHome cfg.xdg.cache.files
        );
      };
      config = {
        directories = optionals cfg.xdg.config.enable (
          if cfg.xdg.config.full then
            [ configHome ]
          else
            getDirectoryPath configHome cfg.xdg.config.directories
        );
        files = optionals (cfg.xdg.config.enable && !cfg.xdg.config.full) (
          getFilePath configHome cfg.xdg.config.files
        );
      };
      data = {
        directories = optionals cfg.xdg.data.enable (
          if cfg.xdg.data.full then [ dataHome ] else getDirectoryPath dataHome cfg.xdg.data.directories
        );
        files = optionals (cfg.xdg.data.enable && !cfg.xdg.data.full) (
          getFilePath dataHome cfg.xdg.data.files
        );
      };
      state = {
        directories = optionals cfg.xdg.state.enable (
          if cfg.xdg.state.full then [ stateHome ] else getDirectoryPath stateHome cfg.xdg.state.directories
        );
        files = optionals (cfg.xdg.state.enable && !cfg.xdg.state.full) (
          getFilePath stateHome cfg.xdg.state.files
        );
      };
    };

  hasPersistence = lib.hasAttrByPath [ "home" "persistence" ] options;
  cfg = config.${namespace}.system.impermanence;
in
{
  # `home.persistence` only exists when Home Manager runs as a NixOS module
  # next to the impermanence NixOS module. Otherwise this module does nothing.
  options.${namespace}.system.impermanence = with types; {
    enable = lib.mkEnableOption "impermanence";
    xdg = {
      userDirs = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to persist the XDG user directories.";
        };
        full = lib.mkOption {
          type = lib.types.bool;
          default = true;
          readOnly = true;
          description = "Whether to persist the XDG user directories as a whole. Always `true`.";
        };
      };
      cache = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to persist the XDG cache entries.";
        };
        full = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether to persist the entire XDG cache directory instead of the listed entries.";
        };
        directories = mkOption {
          type = listOf raw;
          default = [ ];
          description = "Additional XDG cache directories to persist.";
        };
        files = mkOption {
          type = listOf raw;
          default = [ ];
          description = "Additional XDG cache files to persist.";
        };
      };
      config = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to persist the XDG config entries.";
        };
        full = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether to persist the entire XDG config directory instead of the listed entries.";
        };
        directories = mkOption {
          type = listOf raw;
          default = [ ];
          description = "Additional XDG config directories to persist.";
        };
        files = mkOption {
          type = listOf raw;
          default = [ ];
          description = "Additional XDG config files to persist.";
        };
      };
      data = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to persist the XDG data entries.";
        };
        full = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether to persist the entire XDG data directory instead of the listed entries.";
        };
        directories = mkOption {
          type = listOf raw;
          default = [ ];
          description = "Additional XDG data directories to persist.";
        };
        files = mkOption {
          type = listOf raw;
          default = [ ];
          description = "Additional XDG data files to persist.";
        };
      };
      state = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to persist the XDG state entries.";
        };
        full = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether to persist the entire XDG state directory instead of the listed entries.";
        };
        directories = mkOption {
          type = listOf raw;
          default = [ ];
          description = "Additional XDG state directories to persist.";
        };
        files = mkOption {
          type = listOf raw;
          default = [ ];
          description = "Additional XDG state files to persist.";
        };
      };
    };
    directories = mkOption {
      type = listOf raw;
      default = [ ];
      description = "Additional directories to persist, relative to the home directory.";
    };
    files = mkOption {
      type = listOf raw;
      default = [ ];
      description = "Additional files to persist, relative to the home directory.";
    };
    persistencePath = mkOption {
      type = str;
      default = "/persistent";
      description = "Mount point of the persistent storage.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `home.persistence.<persistencePath>`.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) (
    optionalAttrs hasPersistence {
      home.persistence.${cfg.persistencePath} = lib.mkMerge [
        {
          # Several modules may persist the same path (for example the
          # Antigravity apps all share ~/.gemini). Merge them before handing
          # the list to impermanence, which asserts that entries are unique.
          files = lib.unique (
            xdg.cache.files ++ xdg.config.files ++ xdg.data.files ++ xdg.state.files ++ cfg.files
          );
          # Modes are dropped here. Set permissions on the persistent copies
          # yourself and copy existing files there intact.
          directories = lib.unique (
            map (x: if builtins.isAttrs x then builtins.removeAttrs x [ "mode" ] else x) (
              [
                {
                  directory = ".ssh";
                  mode = "0700";
                }
                {
                  directory = ".pki";
                  mode = "0700";
                }
              ]
              ++ xdg.userDirs
              ++ xdg.cache.directories
              ++ xdg.config.directories
              ++ xdg.data.directories
              ++ xdg.state.directories
              ++ cfg.directories
            )
          );
        }
        cfg.extraOptions
      ];

      age.identityPaths = mkDefault [
        "${cfg.persistencePath}${config.home.homeDirectory}/.ssh/id_ed25519"
        "${cfg.persistencePath}${config.home.homeDirectory}/.ssh/id_rsa"
      ];
    }
  );
}
