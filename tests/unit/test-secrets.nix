# lib.cattery.secrets
{
  lib,
  inputs,
  helpers,
  ...
}:
let
  inherit (helpers)
    assertAttrNames
    assertEq
    assertSubset
    mkSuite
    test
    ;
  inherit (inputs.self.lib.cattery) secrets;

  currentInfo = {
    host = "box";
    user = "cat";
  };

  # Declares `app` with the given option builder and returns its value.
  evalApp =
    mkOption: args: definitions:
    (lib.evalModules {
      modules = [
        {
          options.app = mkOption (
            {
              appName = "demo";
              configNames = [ "app.conf" ];
              inherit currentInfo;
              buildTargetPath = source: "/run/agenix/${source}";
            }
            // args
          );
        }
      ]
      ++ map (d: { app = d; }) definitions;
    }).config.app;

  system = evalApp secrets.mkAppSecretsOption;
  home = evalApp secrets.mkHomeAppSecretsOption;

  # The declared sub-options of an app secrets option.
  optionOf =
    mkOption:
    (mkOption {
      appName = "demo";
      inherit currentInfo;
    }).type.getSubOptions
      [ ];

  # A `cattery.secrets`-like set built from the shared option helpers.
  secretSet =
    (lib.evalModules {
      modules = [
        {
          options.set = secrets.secretSetOptions {
            prefixPath = "hosts/box/";
            mkFileType =
              { filePrefixPath, secretPrefixName, ... }:
              lib.types.submodule (
                { name, config, ... }:
                {
                  options = secrets.secretFileOptions {
                    inherit
                      name
                      config
                      filePrefixPath
                      secretPrefixName
                      ;
                    ageSecrets = { };
                    secretsPath = "/keys";
                  };
                }
              );
          };
          config.set = {
            global.files."a/token" = { };
            users.cat.files."b/key".mode = "0440";
          };
        }
      ];
    }).config.set;

  # A system app with a fixed file, an extra configured file and a custom owner.
  nginx = system {
    appName = "nginx";
    dirPath = "nginx/conf.d";
    fixedConfig = [
      {
        name = "cert";
        fileName = "cert.pem";
        description = "TLS certificate.";
      }
    ];
    owner = "nginx";
    mode = "0440";
  } [ ];
in
mkSuite {
  scopes = [
    (test "scopeList names every scope" (
      assertEq secrets.scopeList [
        "hosts-global"
        "hosts-user"
        "shared-global"
        "shared-user"
      ]
    ))
    (test "getSecretPrefix maps each scope" (
      assertEq (map (s: secrets.getSecretPrefix s "box" "cat") secrets.scopeList) [
        "hosts/box/global"
        "hosts/box/users/cat"
        "shared/global"
        "shared/users/cat"
      ]
    ))
    (test "getSecretPrefix is empty for an unknown scope" (
      assertEq (secrets.getSecretPrefix "other" "box" "cat") ""
    ))
  ];

  mkMappingOption = [
    (test "fills defaults and builds the target from the source" (
      assertSubset
        (lib.evalModules {
          modules = [
            {
              options.files = lib.mkOption {
                type = lib.types.attrsOf (
                  secrets.mkMappingOption {
                    fileName = "a.conf";
                    source = "demo/a.conf";
                    buildTarget = source: "/secrets/${source}";
                    owner = "svc";
                  }
                );
              };
              config.files.a = { };
            }
          ];
        }).config.files.a
        {
          name = "a";
          fileName = "a.conf";
          source = "demo/a.conf";
          target = "/secrets/demo/a.conf";
          mode = "0400";
          owner = "svc";
          group = null;
        }
    ))
  ];

  mkAppSecretsOption = [
    (test "is enabled with root ownership by default" (
      assertSubset (system { } [ ]) {
        enable = true;
        scope = "hosts-global";
        owner = "root";
        group = null;
        mode = "0400";
        configNames = [ "app.conf" ];
      }
    ))
    (test "follows the enable argument" (assertEq (system { enable = false; } [ ]).enable false))
    (test "declares one file per configName" (assertAttrNames (system { } [ ]).files [ "app.conf" ]))
    (test "maps a file below dirPath and the scope prefix" (
      assertSubset (system { } [ ]).files."app.conf" {
        fileName = "app.conf";
        source = "demo/app.conf";
        target = "/run/agenix/hosts/box/global/demo/app.conf";
        owner = "root";
        mode = "0400";
      }
    ))
    (test "adds configNames set by the user" (
      assertAttrNames (system { } [ { configNames = [ "extra.conf" ]; } ]).files [ "extra.conf" ]
    ))
    (test "combines fixed files with configured files" (
      assertAttrNames nginx.files [
        "app.conf"
        "cert"
      ]
    ))
    (test "uses fileName and the parent owner for fixed files" (
      assertSubset nginx.files.cert {
        fileName = "cert.pem";
        source = "nginx/conf.d/cert.pem";
        target = "/run/agenix/hosts/box/global/nginx/conf.d/cert.pem";
        owner = "nginx";
        group = null;
        mode = "0440";
      }
    ))
    (test "exposes hosts-global mapping files" (
      assertEq nginx.secretMappingFiles {
        hosts.global.files = {
          "nginx/conf.d/app.conf" = {
            mode = "0440";
            owner = "nginx";
          };
          "nginx/conf.d/cert.pem" = {
            mode = "0440";
            owner = "nginx";
          };
        };
      }
    ))
    (test "exposes hosts-user mapping files for a user scope" (
      assertEq (system { scope = "hosts-user"; } [ ]).secretMappingFiles {
        hosts.users.cat.files."demo/app.conf" = {
          mode = "0400";
          owner = "cat";
        };
      }
    ))
    (test "links etc files below etc.dirPath" (
      assertEq nginx.etc.files {
        "nginx/conf.d/app.conf".source = "/run/agenix/hosts/box/global/nginx/conf.d/app.conf";
        "nginx/conf.d/cert.pem".source = "/run/agenix/hosts/box/global/nginx/conf.d/cert.pem";
      }
    ))
    (test "copies etc files with ownership when symlinks are off" (
      assertEq (system { } [ { etc.useSymlink = false; } ]).etc.files {
        "demo/app.conf" = {
          source = "/run/agenix/hosts/box/global/demo/app.conf";
          mode = "0400";
          user = "root";
        };
      }
    ))
    (test "copied etc files use the owner set on the file" (
      assertSubset
        (system { } [
          {
            etc.useSymlink = false;
            files."app.conf".owner = "svc";
          }
        ]).etc.files."demo/app.conf"
        { user = "svc"; }
    ))
    (test "copied etc files use the owner set on the app" (
      assertEq
        (system { } [
          {
            etc.useSymlink = false;
            owner = "svc";
          }
        ]).etc.files."demo/app.conf"
        {
          source = "/run/agenix/hosts/box/global/demo/app.conf";
          mode = "0400";
          user = "svc";
        }
    ))
    (test "mapping files follow a scope set by the user" (
      assertEq (system { } [ { scope = "shared-user"; } ]).secretMappingFiles {
        shared.users.cat.files."demo/app.conf" = {
          mode = "0400";
          owner = "cat";
        };
      }
    ))
    (test "honors an explicit owner in a user scope" (
      assertEq
        (system { owner = "root"; } [
          {
            scope = "hosts-user";
          }
        ]).files."app.conf".owner
        "root"
    ))
    (test "passes explicit group overrides to agenix and copied etc files" (
      let
        app = system { group = "readers"; } [
          {
            owner = "svc";
            etc.useSymlink = false;
            configNames = [
              "app.conf"
              "other.conf"
            ];
            files."other.conf".group = "other";
          }
        ];
      in
      assertEq
        (map
          (name: [
            app.secretMappingFiles.hosts.global.files."${name}".group
            app.etc.files."${name}".group
          ])
          [
            "demo/app.conf"
            "demo/other.conf"
          ]
        )
        [
          [
            "readers"
            "readers"
          ]
          [
            "other"
            "other"
          ]
        ]
    ))
    (test "secretMappingFiles is internal" (
      assertSubset (optionOf secrets.mkAppSecretsOption).secretMappingFiles {
        internal = true;
        visible = false;
        readOnly = true;
      }
    ))
  ];

  mkHomeAppSecretsOption = [
    (test "defaults to the hosts-user scope" (
      assertSubset (home { } [ ]) {
        enable = true;
        scope = "hosts-user";
        mode = "0400";
      }
    ))
    (test "maps a file below the user prefix" (
      assertSubset (home { } [ ]).files."app.conf" {
        source = "demo/app.conf";
        target = "/run/agenix/hosts/box/users/cat/demo/app.conf";
        mode = "0400";
      }
    ))
    (test "exposes hosts-user mapping files" (
      assertEq (home { } [ ]).secretMappingFiles {
        hosts.users.cat.files."demo/app.conf".mode = "0400";
      }
    ))
    (test "exposes shared-global mapping files" (
      assertEq (home { scope = "shared-global"; } [ ]).secretMappingFiles {
        shared.global.files."demo/app.conf".mode = "0400";
      }
    ))
    (test "mapping files follow a scope set by the user" (
      assertEq (home { } [ { scope = "shared-user"; } ]).secretMappingFiles {
        shared.users.cat.files."demo/app.conf".mode = "0400";
      }
    ))
    (test "secretMappingFiles is internal" (
      assertSubset (optionOf secrets.mkHomeAppSecretsOption).secretMappingFiles {
        internal = true;
        visible = false;
        readOnly = true;
      }
    ))
    (test "has no etc or ownership options" (
      assertEq (builtins.filter (n: (home { } [ ]) ? ${n}) [
        "etc"
        "owner"
        "group"
      ]) [ ]
    ))
  ];

  secretSet = [
    (test "names files below the set prefix" (
      assertSubset secretSet {
        global.files."a/token" = {
          secretName = "hosts/box/global/a/token";
          file = "/keys/hosts/box/global/a/token.age";
          mode = "0400";
          symlink = true;
        };
        users.cat.files."b/key" = {
          secretName = "hosts/box/users/cat/b/key";
          file = "/keys/hosts/box/users/cat/b/key.age";
          mode = "0440";
        };
      }
    ))
    (test "toAgeSecrets keys entries by secretName" (
      assertAttrNames (secrets.toAgeSecrets secretSet) [
        "hosts/box/global/a/token"
        "hosts/box/users/cat/b/key"
      ]
    ))
    (test "toAgeSecrets renames secretName to name" (
      assertAttrNames (secrets.toAgeSecrets secretSet)."hosts/box/users/cat/b/key" [
        "file"
        "mode"
        "name"
        "path"
        "symlink"
      ]
    ))
    (test "toAgeSecrets keeps the file settings" (
      assertSubset (secrets.toAgeSecrets secretSet)."hosts/box/users/cat/b/key" {
        name = "hosts/box/users/cat/b/key";
        file = "/keys/hosts/box/users/cat/b/key.age";
        mode = "0440";
        symlink = true;
      }
    ))
  ];
}
