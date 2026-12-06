{ lib, ... }:
let
  inherit (lib)
    types
    optionalAttrs
    mkOption
    foldl'
    concatMapAttrs
    ;

  scopeList = [
    "hosts-global"
    "hosts-user"
    "shared-global"
    "shared-user"
  ];

  getSecretPrefix =
    scope: host: user:
    if scope == "hosts-global" then
      "hosts/${host}/global"
    else if scope == "hosts-user" then
      "hosts/${host}/users/${user}"
    else if scope == "shared-global" then
      "shared/global"
    else if scope == "shared-user" then
      "shared/users/${user}"
    else
      "";

  # Places per-file secret settings below the `cattery.secrets` set of a scope.
  scopedSecretFiles =
    scope: user: files:
    if scope == "hosts-global" then
      { hosts.global.files = files; }
    else if scope == "hosts-user" then
      { hosts.users.${user}.files = files; }
    else if scope == "shared-global" then
      { shared.global.files = files; }
    else if scope == "shared-user" then
      { shared.users.${user}.files = files; }
    else
      { };

  # Options of a mapping submodule common to systems and homes.
  mappingOptions =
    {
      name,
      config,
      fileName,
      source,
      buildTarget,
      mode,
      description,
    }:
    {
      name = mkOption {
        type = types.str;
        default = name;
        readOnly = true;
        description = "Logical name of the secret file mapping.";
      };
      fileName = mkOption {
        type = types.str;
        default = fileName;
        description = "File name of the mapped secret.";
      };
      source = mkOption {
        type = types.str;
        default = source;
        inherit description;
      };
      target = mkOption {
        type = types.str;
        default = buildTarget config.source;
        readOnly = true;
        inherit description;
      };
      mode = mkOption {
        type = types.str;
        default = mode;
        description = "File mode of the mapped secret.";
      };
    };

  ownershipOptions =
    { owner, group }:
    {
      owner = mkOption {
        type = types.str;
        default = owner;
        description = "Owner of the files.";
      };
      group = mkOption {
        type = types.nullOr types.str;
        default = group;
        description = ''
          Group of the files. With null, decrypted secrets use the owner's
          primary group or GID 0, and copied files use the platform's
          {option}`environment.etc` default.
        '';
      };
    };

  # Options of an app secrets submodule common to systems and homes. Each
  # file option is built by `mkFileType` from its file name, source and target.
  appSecretsOptions =
    {
      config,
      enable,
      appName,
      dirPath,
      configNames,
      fixedConfig,
      scope,
      currentInfo,
      buildTargetPath,
      mode,
      mkFileType,
    }:
    {
      enable = mkOption {
        type = types.bool;
        default = enable;
        description = "Whether to enable ${appName} secrets.";
      };
      scope = mkOption {
        type = types.enum scopeList;
        default = scope;
        description = "Secret storage scope for ${appName} secrets.";
      };
      configNames = mkOption {
        type = types.listOf types.str;
        default = configNames;
        description = "Additional configuration file names mapped as ${appName} secrets.";
      };
      files = foldl' (
        acc: item:
        let
          description = item.description or "The ${item.name} configuration file.";
        in
        acc
        // {
          ${item.name} = mkOption {
            type = mkFileType {
              fileName = item.fileName or item.name;
              source = "${dirPath}/${item.fileName or item.name}";
              buildTarget =
                source:
                buildTargetPath "${
                  getSecretPrefix config.scope (currentInfo.host or "localhost") (currentInfo.user or "root")
                }/${source}";
              inherit description;
            };
            default = { };
            inherit description;
          };
        }
      ) { } (fixedConfig ++ map (name: { inherit name; }) config.configNames);
      mode = mkOption {
        type = types.str;
        default = mode;
        description = "Default file mode of the mapped ${appName} secret files.";
      };
    };

  # The `secretMappingFiles` option. `fileSettings` selects the settings each
  # mapped file passes to `cattery.secrets`.
  secretMappingFilesOption =
    {
      config,
      currentInfo,
      fileSettings,
    }:
    mkOption {
      type = types.attrs;
      default = scopedSecretFiles config.scope (currentInfo.user or "root") (
        concatMapAttrs (_: item: { ${item.source} = fileSettings item; }) config.files
      );
      readOnly = true;
      internal = true;
      visible = false;
      description = "Generated secret file definitions for the selected scope.";
    };

  # Options of a secret file submodule below `cattery.secrets.{hosts,shared}`.
  # Systems add ownership options next to it.
  secretFileOptions =
    {
      name,
      config,
      ageSecrets,
      secretsPath,
      filePrefixPath,
      secretPrefixName ? filePrefixPath,
    }:
    {
      name = mkOption {
        type = types.str;
        default = name;
        description = "Local name of the secret.";
      };
      secretName = mkOption {
        type = types.str;
        default = "${secretPrefixName}/${config.name}";
        description = "Fully qualified name used as the key in {option}`age.secrets`.";
      };
      file = mkOption {
        type = types.path;
        default = "${secretsPath}/${filePrefixPath}/${config.name}.age";
        description = "Path to the age-encrypted secret file.";
      };
      mode = mkOption {
        type = types.str;
        default = "0400";
        description = "File mode of the decrypted secret.";
      };
      path = mkOption {
        type = types.str;
        default = ageSecrets.${config.secretName}.path;
        readOnly = true;
        description = "Path of the decrypted secret.";
      };
      symlink = mkOption {
        type = types.bool;
        default = true;
        description = "Whether to symlink the decrypted secret to its destination.";
      };
    };

  # The `users.<name>.files` and `global.files` options of a secret set.
  # `mkFileType` gets the default owner and the prefixes of each file.
  secretSetOptions =
    {
      prefixPath,
      prefixName ? prefixPath,
      mkFileType,
    }:
    {
      users = mkOption {
        type = types.attrsOf (
          types.submodule (
            { name, ... }:
            {
              options.files = mkOption {
                type = types.attrsOf (mkFileType {
                  owner = name;
                  filePrefixPath = "${prefixPath}users/${name}";
                  secretPrefixName = "${prefixName}users/${name}";
                });
                default = { };
                description = "Secret files of this user.";
              };
            }
          )
        );
        default = { };
        description = "Per-user secret files.";
      };
      global.files = mkOption {
        type = types.attrsOf (mkFileType {
          owner = "root";
          filePrefixPath = "${prefixPath}global";
          secretPrefixName = "${prefixName}global";
        });
        default = { };
        description = "Secret files shared by all users.";
      };
    };

  # Flattens a secret set into `age.secrets` entries named by `secretName`.
  toAgeSecrets =
    set:
    let
      globalFiles = builtins.attrValues set.global.files;
      usersFiles = builtins.concatMap (x: builtins.attrValues x.files) (builtins.attrValues set.users);
    in
    foldl' (
      acc: x:
      acc
      // {
        ${x.secretName} = builtins.removeAttrs x [ "secretName" ] // {
          name = x.secretName;
        };
      }
    ) { } (globalFiles ++ usersFiles);

  mkMappingOption =
    {
      fileName,
      source,
      buildTarget ? (source: source),
      owner ? "root",
      group ? null,
      mode ? "0400", # Read-only
      description ? "Mapped secret file path.",
      ...
    }:
    types.submodule (
      { name, config, ... }:
      {
        options =
          mappingOptions {
            inherit
              name
              config
              fileName
              source
              buildTarget
              mode
              description
              ;
          }
          // ownershipOptions { inherit owner group; };
      }
    );

  mkHomeMappingOption =
    {
      fileName,
      source,
      buildTarget ? (source: source),
      mode ? "0400", # Read-only
      description ? "Mapped secret file path.",
      ...
    }:
    types.submodule (
      { name, config, ... }:
      {
        options = mappingOptions {
          inherit
            name
            config
            fileName
            source
            buildTarget
            mode
            description
            ;
        };
      }
    );

  mkAppSecretsOption =
    {
      enable ? true,
      appName,
      dirPath ? appName,
      configNames ? [ ],
      fixedConfig ? [ ],
      scope ? "hosts-global",
      currentInfo,
      buildTargetPath ? (sourcePath: sourcePath),
      owner ? null,
      group ? null,
      mode ? "0400", # Read-only
      ...
    }:
    mkOption {
      type = types.submodule (
        { config, ... }:
        {
          options =
            appSecretsOptions {
              inherit
                config
                enable
                appName
                dirPath
                configNames
                fixedConfig
                scope
                currentInfo
                buildTargetPath
                mode
                ;
              mkFileType =
                file:
                mkMappingOption (
                  file
                  // {
                    inherit (config) owner group mode;
                  }
                );
            }
            // ownershipOptions {
              inherit group;
              owner =
                if owner != null then
                  owner
                else if config.scope == "hosts-user" || config.scope == "shared-user" then
                  currentInfo.user or "root"
                else
                  "root";
            }
            // {
              etc = {
                enable = mkOption {
                  type = types.bool;
                  default = true;
                  description = "Whether to link the secret files into {file}`/etc`.";
                };
                useSymlink = mkOption {
                  type = types.bool;
                  default = true;
                  description = "Whether to link the secret files into {file}`/etc` as symlinks.";
                };
                dirPath = mkOption {
                  type = types.str;
                  default = dirPath;
                  description = "Directory below {file}`/etc` the secret files are linked into.";
                };
                files = mkOption {
                  type = types.attrs;
                  default = concatMapAttrs (_: item: {
                    "${config.etc.dirPath}/${item.fileName}" = {
                      source = item.target;
                    }
                    // optionalAttrs (!config.etc.useSymlink) {
                      inherit (item) mode;
                      user = item.owner;
                    }
                    // optionalAttrs (!config.etc.useSymlink && item.group != null) {
                      inherit (item) group;
                    };
                  }) config.files;
                  readOnly = true;
                  description = "Generated {option}`environment.etc` entries for the mapped secret files.";
                };
              };
              secretMappingFiles = secretMappingFilesOption {
                inherit config currentInfo;
                fileSettings =
                  item:
                  { inherit (item) mode owner; } // optionalAttrs (item.group != null) { inherit (item) group; };
              };
            };
        }
      );
      default = { };
      description = "Secret file mappings for ${appName}.";
    };

  mkHomeAppSecretsOption =
    {
      enable ? true,
      appName,
      dirPath ? appName,
      configNames ? [ ],
      fixedConfig ? [ ],
      scope ? "hosts-user",
      currentInfo,
      buildTargetPath ? (sourcePath: sourcePath),
      mode ? "0400", # Read-only
      ...
    }:
    mkOption {
      type = types.submodule (
        { config, ... }:
        {
          options =
            appSecretsOptions {
              inherit
                config
                enable
                appName
                dirPath
                configNames
                fixedConfig
                scope
                currentInfo
                buildTargetPath
                mode
                ;
              mkFileType = file: mkHomeMappingOption (file // { inherit (config) mode; });
            }
            // {
              secretMappingFiles = secretMappingFilesOption {
                inherit config currentInfo;
                fileSettings = item: { inherit (item) mode; };
              };
            };
        }
      );
      default = { };
      description = "Secret file mappings for ${appName}.";
    };
in
{
  inherit
    scopeList
    getSecretPrefix
    secretFileOptions
    secretSetOptions
    toAgeSecrets
    mkMappingOption
    mkHomeMappingOption
    mkAppSecretsOption
    mkHomeAppSecretsOption
    ;
}
