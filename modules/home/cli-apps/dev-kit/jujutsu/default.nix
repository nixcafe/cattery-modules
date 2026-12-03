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
      backend = mkOption {
        type = types.nullOr (
          types.enum [
            "gpg"
            "gpgsm"
            "ssh"
          ]
        );
        default = "gpg";
        description = "Signing backend. One of `gpg`, `gpgsm` or `ssh`.";
      };
      behavior = mkOption {
        type = types.nullOr (
          types.enum [
            "drop"
            "keep"
            "own"
            "force"
          ]
        );
        default = "own";
        description = ''
          How Jujutsu signs commits when a change is modified, for example by a
          rebase. `drop` never signs and drops existing signatures, `keep`
          re-signs your own commits that were already signed, `own` signs every
          commit you authored, and `force` signs every commit. With `own`, this
          module also sets `git.sign-on-push`.
        '';
      };
      signer = mkOption {
        type = types.str;
        default =
          if (cfg.signing.backend == "gpg") then
            "${pkgs.gnupg}/bin/gpg2"
          else if (cfg.signing.backend == "gpgsm") then
            "${pkgs.gnupg}/bin/gpgsm"
          else
            "${pkgs.openssh}/bin/ssh-keygen";
        description = "Path to the program used by the signing backend.";
      };
    };
  };

  cfg = config.${namespace}.cli-apps.dev-kit.jujutsu;
in
{
  options.${namespace}.cli-apps.dev-kit.jujutsu = with types; {
    enable = lib.mkEnableOption "Jujutsu";
    signing = mkOption {
      type = nullOr signModule;
      default = if ((user.gpg.signKey or null) != null) then { } else null;
      description = "Commit signing settings, or `null` to disable signing.";
    };
    ignores = mkOption {
      type = listOf str;
      default = [ ];
      example = [
        "*~"
        "*.swp"
      ];
      description = "Paths ignored by Jujutsu in every repository.";
    };
    settings = mkOption {
      type = attrs;
      default = { };
      description = "Settings merged into {option}`programs.jujutsu.settings`.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `programs.jujutsu`.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      # tui
      # lazyjj
      jjui
      # jj-fzf
    ];

    programs = {
      jujutsu = lib.mkMerge [
        {
          enable = true;

          settings = mkMerge [
            {
              user = mkMerge [
                (optionalAttrs ((user.realName or null) != null) {
                  name = user.realName;
                })
                (optionalAttrs ((user.email.address or null) != null) {
                  email = user.email.address;
                })
              ];

              git = {
                auto-local-bookmark = true;

                abandon-unreachable-commits = true;

                # Sign commits when pushing them.
                sign-on-push = lib.mkIf (cfg.signing != null && cfg.signing.behavior == "own") true;
              };

              ui = {
                default-command = [
                  "log"
                  "--patch"
                  "--summary"
                ];
              };

              signing = mkMerge [
                (optionalAttrs (cfg.signing != null) {
                  inherit (cfg.signing) backend behavior key;

                  backends = mkMerge [
                    (optionalAttrs (cfg.signing.backend == "gpg") {
                      gpg = {
                        program = cfg.signing.signer;
                      };
                    })

                    (optionalAttrs (cfg.signing.backend == "gpgsm") {
                      gpgsm = {
                        program = cfg.signing.signer;
                      };
                    })

                    (optionalAttrs (cfg.signing.backend == "ssh") {
                      ssh = {
                        program = cfg.signing.signer;
                        allowed-signers = "${user.home}/.ssh/allowed_signers";
                      };
                    })
                  ];
                })
              ];

              core = {
                ignore = cfg.ignores;
              };
            }

            cfg.settings
          ];
        }
        cfg.extraOptions
      ];
    };
  };

}
