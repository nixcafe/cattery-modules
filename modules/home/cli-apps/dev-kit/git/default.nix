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
    mkMerge
    optionalAttrs
    ;
  inherit (pkgs.stdenv.hostPlatform) isLinux isDarwin;
  inherit (config.${namespace}) user;

  signModule = types.submodule {
    options = {
      key = mkOption {
        type = types.nullOr types.str;
        default = user.gpg.signKey or null;
        description = ''
          GPG key fingerprint used for signing, or `null` to let GnuPG pick a
          key from the commit author.
        '';
      };
      format = mkOption {
        type = types.nullOr (
          types.enum [
            "openpgp"
            "ssh"
            "x509"
          ]
        );
        default = "openpgp";
        description = "Signing format. One of `openpgp`, `ssh` or `x509`.";
      };
      signByDefault = mkOption {
        type = types.bool;
        default = true;
        description = "Whether commits and tags should be signed by default.";
      };
      signer = mkOption {
        type = types.str;
        default = "${pkgs.gnupg}/bin/gpg2";
        defaultText = "\${pkgs.gnupg}/bin/gpg2";
        description = "Path to the GnuPG binary used for signing.";
      };
    };
  };

  cfg = config.${namespace}.cli-apps.dev-kit.git;
in
{
  options.${namespace}.cli-apps.dev-kit.git = with types; {
    enable = lib.mkEnableOption "Git";
    signing = mkOption {
      type = nullOr signModule;
      default = if ((user.gpg.signKey or null) != null) then { } else null;
      description = "Commit and tag signing settings, or `null` to disable signing.";
    };
    sendEmail = mkOption {
      type = nullOr (submodule {
        options = {
          smtpserver = mkOption {
            type = nullOr str;
            default = user.email.smtp.host or null;
            description = "SMTP server used by {command}`git send-email`.";
          };
          smtpserverport = mkOption {
            type = nullOr port;
            default = user.email.smtp.port or 587;
            description = "SMTP server port.";
          };
          smtpencryption = mkOption {
            type = nullOr str;
            default = "tls";
            description = "SMTP encryption method, such as `tls` or `ssl`.";
          };
          smtpuser = mkOption {
            type = nullOr str;
            default = user.email.userName or null;
            description = "SMTP user name.";
          };
          confirm = mkOption {
            type = enum [
              "always"
              "never"
              # Confirm when send-email added addresses from the patch to Cc.
              "cc"
              # Confirm the first message when using --compose.
              "compose"
              # Equivalent to cc and compose.
              "auto"
            ];
            default = "auto";
            description = "When {command}`git send-email` asks for confirmation before sending.";
          };
        };
      });
      default = null;
      description = "Settings for {command}`git send-email`, or `null` to leave them unset.";
    };
    includes = mkOption {
      type = listOf attrs;
      default = [ ];
      description = "Entries assigned to {option}`programs.git.includes`.";
    };
    ignores = mkOption {
      type = listOf str;
      default = [ ];
      example = [
        "*~"
        "*.swp"
      ];
      description = "Paths ignored by Git in every repository.";
    };
    settings = mkOption {
      type = attrs;
      default = { };
      description = "Settings merged into {option}`programs.git.settings`.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `programs.git`.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Git credential helper on Linux
    home.packages = lib.optionals isLinux [ pkgs.libsecret ];

    programs = {
      git = lib.mkMerge [
        {
          inherit (cfg)
            ignores
            includes
            ;
          enable = true;
          package = pkgs.gitFull;
          lfs.enable = true;

          settings = mkMerge [
            (optionalAttrs (cfg.sendEmail != null) { sendemail = cfg.sendEmail; })

            (optionalAttrs isLinux {
              credential.helper = "/etc/profiles/per-user/$(whoami)/bin/git-credential-libsecret";
            })

            # gitFull ships git-credential-osxkeychain on Darwin.
            (optionalAttrs isDarwin {
              credential.helper = "osxkeychain";
            })

            (optionalAttrs ((user.realName or null) != null) { user.name = user.realName; })
            (optionalAttrs ((user.email.address or null) != null) { user.email = user.email.address; })

            cfg.settings
          ];
        }
        (optionalAttrs (cfg.signing != null) { inherit (cfg) signing; })
        cfg.extraOptions
      ];

      lazygit.enable = true;

      difftastic = {
        enable = true;
        git.enable = true;
      };
    };

    home.shellAliases = {
      diff = "difft";
    };
  };

}
