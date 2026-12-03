{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  inherit (lib)
    mkDefault
    mkIf
    mkMerge
    mkOption
    types
    optionalAttrs
    listToAttrs
    ;

  inherit (cfg) name;
  home = if isLinux then "/home/${name}" else "/Users/${name}";

  cfg = config.${namespace}.user;
in
{
  options.${namespace}.user = with types; {
    addToAccounts = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to register the user's email, calendar and contact accounts
        under {option}`accounts`.
      '';
    };
    injectHomeUser = mkOption {
      type = bool;
      default = cfg.settings.injectHomeUser or true;
      description = ''
        Whether to set {option}`home.username` and {option}`home.homeDirectory`.
        Disable it when the flake framework, such as purr, already sets them.
        The default comes from `settings.injectHomeUser`.
      '';
    };
    name = mkOption {
      type = str;
      default = cfg.settings.name or "nixos";
      description = "Name of the user account.";
    };
    realName = mkOption {
      type = nullOr str;
      default = cfg.settings.realName or cfg.name or null;
      description = "Full name of the user.";
    };
    email = {
      address = mkOption {
        type = nullOr str;
        default = cfg.settings.email.address or null;
        description = "Email address of the user.";
      };
      userName = mkOption {
        type = nullOr str;
        default = cfg.email.address;
        description = "User name on the mail server, used for SMTP, IMAP and JMAP.";
      };
      imap = mkOption {
        type = nullOr (submodule {
          options = {
            host = mkOption {
              type = str;
              example = "imap.example.org";
              description = "Hostname of the IMAP server.";
            };
            port = mkOption {
              type = nullOr port;
              default = 993;
              description = "Port of the IMAP server.";
            };
          };
        });
        default = cfg.settings.email.imap or null;
        description = "IMAP server of the email account.";
      };
      smtp = mkOption {
        type = nullOr (submodule {
          options = {
            host = mkOption {
              type = str;
              example = "smtp.example.org";
              description = "Hostname of the SMTP server.";
            };
            port = mkOption {
              type = nullOr port;
              default = 587;
              description = "Port of the SMTP server.";
            };
          };
        });
        default = cfg.settings.email.smtp or null;
        description = "SMTP server of the email account.";
      };
    };
    calendar = mkOption {
      type = listOf (
        submodule (
          { config, ... }:
          let
            accountName = config.name;
          in
          {
            options = {
              name = mkOption {
                type = str;
                default = "${name}-calendar";
                description = ''
                  Name of the calendar account, used as its identifier and
                  display name.
                '';
              };
              primary = mkOption {
                type = bool;
                default = false;
                description = ''
                  Whether this is the primary calendar account. At most one
                  account can be primary.
                '';
              };
              primaryCollection = mkOption {
                type = nullOr str;
                default = null;
                description = ''
                  Primary collection of the account. Required when the account
                  has several collections.
                '';
              };
              local = mkOption {
                type = submodule {
                  options = {
                    path = mkOption {
                      type = str;
                      default = "${home}/.calendar/${accountName}";
                      description = "Path of the local storage.";
                    };
                    type = mkOption {
                      type = enum [
                        "filesystem"
                        "singlefile"
                      ];
                      default = "filesystem";
                      description = "Type of the storage.";
                    };
                    fileExt = mkOption {
                      type = nullOr str;
                      default = ".ics";
                      description = "File extension of stored items.";
                    };
                    encoding = mkOption {
                      type = nullOr str;
                      default = null;
                      description = "File encoding of items, for both content and file names.";
                    };
                  };
                };
                default = { };
                description = "Local storage of the calendar.";
              };
              remote = mkOption {
                type = nullOr (submodule {
                  options = {
                    type = mkOption {
                      type = enum [
                        "caldav"
                        "http"
                        "google_calendar"
                      ];
                      description = "Type of the storage.";
                    };
                    url = mkOption {
                      type = nullOr str;
                      default = null;
                      description = "URL of the remote storage.";
                    };
                    userName = mkOption {
                      type = nullOr str;
                      default = name;
                      description = "User name for authentication.";
                    };
                    passwordCommand = mkOption {
                      type = nullOr (listOf str);
                      default = null;
                      example = [
                        "pass"
                        "caldav"
                      ];
                      description = "Command that prints the password to standard output.";
                    };
                  };
                });
                default = null;
                description = "Remote storage of the calendar, or `null` for none.";
              };
            };
          }
        )
      );
      default = cfg.settings.calendar or [ ];
      description = ''
        Calendar accounts. When {option}`cattery.user.addToAccounts` is enabled,
        each one is added to `accounts.calendar.accounts.<name>`. Names default
        to `<user>-calendar`.
      '';
    };
    contact = mkOption {
      type = listOf (
        submodule (
          { config, ... }:
          let
            accountName = config.name;
          in
          {
            options = {
              name = mkOption {
                type = str;
                default = "${name}-contact";
                description = ''
                  Name of the contact account, used as its identifier and
                  display name.
                '';
              };
              local = mkOption {
                type = submodule {
                  options = {
                    path = mkOption {
                      type = str;
                      default = "${home}/.contacts/${accountName}";
                      description = "Path of the local storage.";
                    };
                    type = mkOption {
                      type = enum [
                        "filesystem"
                        "singlefile"
                      ];
                      default = "filesystem";
                      description = "Type of the storage.";
                    };
                    fileExt = mkOption {
                      type = nullOr str;
                      default = ".vcf";
                      description = "File extension of stored items.";
                    };
                    encoding = mkOption {
                      type = nullOr str;
                      default = null;
                      description = "File encoding of items, for both content and file names.";
                    };
                  };
                };
                default = { };
                description = "Local storage of the contacts.";
              };
              remote = mkOption {
                type = nullOr (submodule {
                  options = {
                    type = mkOption {
                      type = enum [
                        "carddav"
                        "http"
                        "google_contacts"
                      ];
                      description = "Type of the storage.";
                    };
                    url = mkOption {
                      type = nullOr str;
                      default = null;
                      description = "URL of the remote storage.";
                    };
                    userName = mkOption {
                      type = nullOr str;
                      default = name;
                      description = "User name for authentication.";
                    };
                    passwordCommand = mkOption {
                      type = nullOr (listOf str);
                      default = null;
                      example = [
                        "pass"
                        "carddav"
                      ];
                      description = "Command that prints the password to standard output.";
                    };
                  };
                });
                default = null;
                description = "Remote storage of the contacts, or `null` for none.";
              };
            };
          }
        )
      );
      default = cfg.settings.contact or [ ];
      description = ''
        Contact accounts. When {option}`cattery.user.addToAccounts` is enabled,
        each one is added to `accounts.contact.accounts.<name>`. Names default
        to `<user>-contact`.
      '';
    };
    home = mkOption {
      type = nullOr str;
      default = config.home.homeDirectory;
      readOnly = true;
      description = "Home directory of the user.";
    };
    gpg = {
      signKey = mkOption {
        type = nullOr str;
        default = cfg.settings.gpg.signKey or null;
        description = "GPG key used for signing.";
      };
      encryptKey = mkOption {
        type = nullOr str;
        default = cfg.settings.gpg.encryptKey or null;
        description = "GPG key used for encryption.";
      };
    };
    defaultUserShell = lib.mkOption {
      type = nullOr (either path shellPackage);
      default =
        if (cfg.settings.defaultUserShell or null) != null then
          pkgs.${cfg.settings.defaultUserShell}
        else
          null;
      description = ''
        Login shell of the user. The default comes from the package named by
        `settings.defaultUserShell`.
      '';
    };
    settings = mkOption {
      type = attrs;
      default = { };
      description = "User settings that provide the defaults of the other options.";
    };
  };

  config = mkMerge [
    (mkIf cfg.injectHomeUser {
      home = {
        username = mkDefault name;
        homeDirectory = mkDefault home;
      };
    })

    {
      accounts.email.accounts = lib.mkIf cfg.addToAccounts {
        ${name} = {
          inherit (cfg) realName;
          inherit (cfg.email) address userName imap;
          primary = mkDefault true;
          smtp =
            if cfg.email.smtp != null then
              {
                inherit (cfg.email.smtp) host port;
                tls = optionalAttrs (cfg.email.smtp.port == 587) {
                  enable = true;
                  useStartTls = true;
                };
              }
            else
              null;
          gpg = optionalAttrs (cfg.gpg.encryptKey != null) {
            key = cfg.gpg.encryptKey;
            signByDefault = true;
          };
        };
      };
    }

    (mkIf (cfg.addToAccounts && cfg.calendar != [ ]) {
      accounts.calendar.accounts = listToAttrs (
        map (account: {
          inherit (account) name;
          value = {
            inherit (account)
              primary
              primaryCollection
              local
              remote
              ;
          };
        }) cfg.calendar
      );
    })

    (mkIf (cfg.addToAccounts && cfg.contact != [ ]) {
      accounts.contact.accounts = listToAttrs (
        map (account: {
          inherit (account) name;
          value = {
            inherit (account) local remote;
          };
        }) cfg.contact
      );
    })
  ];
}
