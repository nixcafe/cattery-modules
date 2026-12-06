{
  pkgs,
  config,
  lib,
  namespace,
  purr,
  ...
}:
let
  inherit (purr.meta) isLinux isDarwin;

  cfg = config.${namespace}.services.sing-box;
  settingsFormat = pkgs.formats.json { };

  # The config file installed from the secrets, see ./secrets.
  configFile = "/etc/sing-box/config.json";
  logFile = "/var/log/sing-box.log";

  hasSettings = config.services.sing-box.settings != { };

  secretConfigScript = pkgs.writeShellScript "sing-box-secret-config" ''
    set -eu
    if [ -f "${configFile}" ]; then
      install -T -m 0400 -o "$(stat -Lc %u "$RUNTIME_DIRECTORY")" -g "$(stat -Lc %g "$RUNTIME_DIRECTORY")" \
        "${configFile}" "$RUNTIME_DIRECTORY/config.json"
    ${lib.optionalString (!hasSettings) ''
      else
        rm -f "$RUNTIME_DIRECTORY/config.json"
    ''}
    fi

    ${lib.optionalString (!hasSettings) ''
      # Keep the other config files available when sing-box reads the runtime directory.
      for file in "$RUNTIME_DIRECTORY"/*.json; do
        if [ -L "$file" ] && [ ! -f "$file" ]; then
          rm -f "$file"
        fi
      done
      for file in "$CONFIGURATION_DIRECTORY"/*.json; do
        if [ -f "$file" ] && [ "$file" != "$CONFIGURATION_DIRECTORY/config.json" ]; then
          ln -sfnT "$file" "$RUNTIME_DIRECTORY/''${file##*/}"
        fi
      done
    ''}
  '';

  # Without settings, retain the upstream config directory unless a secret is staged.
  startScript = pkgs.writeShellScript "sing-box-start" ''
    set -eu
    config_dir="$CONFIGURATION_DIRECTORY"
    if [ -f "$RUNTIME_DIRECTORY/config.json" ]; then
      config_dir="$RUNTIME_DIRECTORY"
    fi
    exec ${lib.getExe config.services.sing-box.package} -D "$STATE_DIRECTORY" -C "$config_dir" run
  '';

  # Whether a settings value holds a `_secret` reference.
  hasSecret =
    v:
    if builtins.isAttrs v then
      v ? _secret || lib.any hasSecret (builtins.attrValues v)
    else if builtins.isList v then
      lib.any hasSecret v
    else
      false;
in
{
  options.${namespace}.services.sing-box = {
    enable = lib.mkEnableOption "sing-box";
    package = lib.mkPackageOption pkgs "sing-box" { };
    settings = lib.mkOption {
      type = lib.types.submodule {
        freeformType = settingsFormat.type;
      };
      default = { };
      description = ''
        sing-box configuration. See <https://sing-box.sagernet.org/configuration/>
        for the available options. A config file installed from the secrets at
        {file}`${configFile}` takes precedence.

        On Linux, options containing secret data can be set to an attribute set
        with a `_secret` attribute, the path to a file containing the value. On
        Darwin the settings are written to the Nix store as they are, so
        `_secret` is rejected there.
      '';
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      (lib.optionalAttrs isLinux {
        services.sing-box = {
          inherit (cfg) package settings;
          enable = true;
        };
        systemd.services.sing-box = {
          # Prefer the config file installed from the secrets.
          serviceConfig = {
            # Refresh the copy before reloading a config that normally lives in /etc.
            ExecReload = lib.mkIf (!hasSettings) (
              lib.mkDefault [
                ""
                "+${secretConfigScript}"
                "${lib.getExe' pkgs.coreutils "kill"} -HUP $MAINPID"
              ]
            );
            ExecStart = lib.mkIf (!hasSettings) (
              lib.mkOverride 99 [
                ""
                "${startScript}"
              ]
            );
            ExecStartPre = lib.mkAfter [
              "+${secretConfigScript}"
            ];
          };
        };
      })

      (lib.optionalAttrs isDarwin {
        assertions = [
          {
            assertion = !hasSecret cfg.settings;
            message = "${namespace}.services.sing-box.settings: `_secret` is only supported on Linux.";
          }
        ];

        environment = {
          systemPackages = [ cfg.package ];
          # A config file from the secrets sets `source`, which wins over `text`.
          etc."sing-box/config.json".text = lib.mkIf (cfg.settings != { }) (builtins.toJSON cfg.settings);
        };

        launchd.daemons.sing-box = {
          # Waits for the Nix store volume. -D matches the Linux state directory
          # and is created by sing-box when missing.
          command = "${lib.getExe cfg.package} -D /var/lib/sing-box run -c ${configFile}";
          serviceConfig = {
            KeepAlive = true;
            RunAtLoad = true;
            StandardOutPath = logFile;
            StandardErrorPath = logFile;
          };
        };
      })
    ]
  );
}
