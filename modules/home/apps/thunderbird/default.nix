{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  inherit (lib) mkDefault mkOption types;
  inherit (config.${namespace}) user;

  cfg = config.${namespace}.apps.thunderbird;
in
{
  options.${namespace}.apps.thunderbird = with types; {
    enable = lib.mkEnableOption "Thunderbird";
    search = {
      enable = lib.mkEnableOption "custom search engines in Thunderbird";
      default = mkOption {
        type = str;
        default = "nix-packages";
        description = "Default search engine.";
      };
      privateDefault = mkOption {
        type = str;
        default = "google";
        description = "Default search engine in private windows.";
      };
    };
    settings = mkOption {
      type = attrs;
      default = { };
      description = "Settings assigned to the user's Thunderbird profile.";
    };
    mimeApps.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to register Thunderbird as the default handler for net.thunderbird links.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    programs.thunderbird = {
      enable = true;
      profiles.${user.name} = {
        inherit (cfg) settings;
        isDefault = mkDefault true;
        withExternalGnupg = true;
        search = lib.mkIf cfg.search.enable {
          inherit (cfg.search) default privateDefault;
          force = true;
          order = mkDefault [
            "nix-packages"
            "nixos-options"
            "nixos-wiki"
            "google"
          ];
          engines = mkDefault {
            "nix-packages" = {
              name = "Nix Packages";
              urls = [
                {
                  template = "https://search.nixos.org/packages";
                  params = [
                    {
                      name = "type";
                      value = "packages";
                    }
                    {
                      name = "query";
                      value = "{searchTerms}";
                    }
                  ];
                }
              ];

              icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
              definedAliases = [ "@np" ];
            };

            "nixos-options" = {
              name = "NixOS Options";
              urls = [
                {
                  template = "https://search.nixos.org/options";
                  params = [
                    {
                      name = "type";
                      value = "packages";
                    }
                    {
                      name = "query";
                      value = "{searchTerms}";
                    }
                  ];
                }
              ];

              icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
              definedAliases = [ "@no" ];
            };

            "nixos-wiki" = {
              name = "NixOS Wiki";
              urls = [ { template = "https://wiki.nixos.org/index.php?search={searchTerms}"; } ];
              icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
              updateInterval = 24 * 60 * 60 * 1000; # every day
              definedAliases = [ "@nw" ];
            };

            "google".metaData.alias = "@g"; # builtin engines only support specifying one additional alias
          };
        };
      };
    };

    # Enable Thunderbird for the accounts registered by `cattery.user`.
    accounts = {
      email.accounts = lib.mkIf user.addToAccounts {
        ${user.name}.thunderbird = {
          enable = true;
        };
      };

      calendar.accounts = lib.mkIf (user.addToAccounts && user.calendar != [ ]) (
        lib.listToAttrs (
          map (account: {
            inherit (account) name;
            value = {
              thunderbird.enable = true;
            };
          }) user.calendar
        )
      );

      contact.accounts = lib.mkIf (user.addToAccounts && user.contact != [ ]) (
        lib.listToAttrs (
          map (account: {
            inherit (account) name;
            value = {
              thunderbird.enable = true;
            };
          }) user.contact
        )
      );
    };

    xdg.mimeApps.defaultApplications = lib.mkIf cfg.mimeApps.enable {
      "x-scheme-handler/net.thunderbird" = mkDefault [ "thunderbird.desktop" ];
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".thunderbird"
      ];
      xdg.cache.directories = [
        "thunderbird"
      ];
    };
  };

}
