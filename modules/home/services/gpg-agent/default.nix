{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  inherit (lib)
    types
    mkOption
    ;

  cfg = config.${namespace}.services.gpg-agent;
  cfgDesktop = config.${namespace}.desktop;
in
{
  options.${namespace}.services.gpg-agent = {
    enable = lib.mkEnableOption "the GnuPG agent";
    enableSshSupport = lib.mkEnableOption "SSH support in the GnuPG agent";
    enableExtraSocket = lib.mkEnableOption "the extra socket of the GnuPG agent, used for agent forwarding";
    verbose = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to produce verbose output.";
    };
    sshKeys = mkOption {
      type = types.nullOr (types.listOf types.str);
      default = null;
      description = "Keygrips of the GPG keys exposed as SSH keys.";
    };
    extraConfig = mkOption {
      type = types.lines;
      default = "";
      example = ''
        allow-emacs-pinentry
        allow-loopback-pinentry
      '';
      description = "Extra lines appended to {file}`gpg-agent.conf`.";
    };
    pinentry = {
      package = mkOption {
        type = types.nullOr types.package;
        default =
          if isDarwin then
            pkgs.pinentry_mac
          else if cfgDesktop.plasma.enable then
            pkgs.pinentry-qt
          else
            pkgs.pinentry-curses;
        description = ''
          Pinentry package. When not `null`, it sets `pinentry-program` in
          {file}`gpg-agent.conf`. `pinentry-gnome3` may need `pkgs.gcr` in
          {option}`home.packages` outside GNOME.
        '';
      };

      program = mkOption {
        type = types.nullOr types.str;
        default =
          if isDarwin then
            "pinentry-mac"
          else if cfgDesktop.plasma.enable then
            "pinentry-qt"
          else
            "pinentry-curses";
        example = "pinentry-wayprompt";
        description = "Program to look up in `pinentry.package`.";
      };
    };

    extraOptions = mkOption {
      type = types.attrs;
      default = { };
      description = "Additional options merged into `services.gpg-agent`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.gpg-agent = lib.mkMerge [
      {
        inherit (cfg)
          extraConfig
          enableSshSupport
          enableExtraSocket
          sshKeys
          verbose
          ;

        enable = true;
        pinentry = {
          inherit (cfg.pinentry)
            package
            program
            ;
        };
      }
      cfg.extraOptions
    ];
  };
}
