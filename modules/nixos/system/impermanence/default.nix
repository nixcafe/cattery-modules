{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault mkOption types;

  identityPaths =
    if (config.services.openssh.enable or false) then
      map (e: e.path) (
        lib.filter (e: e.type == "rsa" || e.type == "ed25519") config.services.openssh.hostKeys
      )
    else
      [
        "/etc/ssh/ssh_host_ed25519_key"
        "/etc/ssh/ssh_host_rsa_key"
      ];

  cfg = config.${namespace}.system.impermanence;
in
{
  options.${namespace}.system.impermanence = with types; {
    enable = lib.mkEnableOption "impermanence";
    directories = mkOption {
      type = listOf raw;
      default = [ ];
      description = "Additional directories to persist.";
    };
    files = mkOption {
      type = listOf raw;
      default = [ ];
      description = "Additional files to persist.";
    };
    persistencePath = mkOption {
      type = str;
      default = "/persistent";
      description = "Mount point of the persistent storage.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `environment.persistence.<persistencePath>`.";
    };
  };

  config = lib.mkIf cfg.enable {
    # See https://github.com/nix-community/impermanence#system-setup
    environment.persistence.${cfg.persistencePath} = lib.mkMerge [
      {
        enable = true;
        hideMounts = true;
        directories = [
          # var
          "/var/log"
          "/var/lib"
          # etc
          "/etc/NetworkManager/system-connections"
          "/etc/ssh"
        ]
        ++ cfg.directories;
        files = [
          "/etc/machine-id"
        ]
        ++ cfg.files;
      }
      cfg.extraOptions
    ];

    age.identityPaths = mkDefault (map (x: "${cfg.persistencePath}${x}") identityPaths);
  };

}
