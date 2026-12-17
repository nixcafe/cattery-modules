{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.${namespace}.services.github-runners;
  dataDir = if cfg.dataDir == null then null else lib.removeSuffix "/" cfg.dataDir;
  validComponent =
    part:
    !lib.elem part [
      ""
      "."
      ".."
    ]
    && !lib.hasInfix "/" part;
  validPath =
    path:
    lib.hasPrefix "/" path && lib.all validComponent (lib.splitString "/" (lib.removePrefix "/" path));
  instances = lib.filterAttrs (_: runner: runner.enable) cfg.instances;
  files = config.${namespace}.secrets.hosts.global.files;

  # Share caches between runners with the same account without changing
  # ownership back and forth when several accounts use the same volume.
  owner = runner: if runner.user == null then "_github-runner" else runner.user;
  multipleUsers = lib.length (lib.unique (map owner (lib.attrValues instances))) > 1;
  caches =
    runner:
    let
      base = "cache" + lib.optionalString multipleUsers "/${owner runner}";
    in
    {
      RUNNER_TOOL_CACHE = "${base}/toolcache";
      XDG_CACHE_HOME = "${base}/xdg";
      XDG_DATA_HOME = "${base}/xdg-data";
      XDG_STATE_HOME = "${base}/xdg-state";
      CARGO_HOME = "${base}/cargo";
      RUSTUP_HOME = "${base}/rustup";
      NPM_CONFIG_CACHE = "${base}/npm";
      PNPM_HOME = "${base}/pnpm";
      YARN_CACHE_FOLDER = "${base}/yarn";
      BUN_INSTALL_CACHE_DIR = "${base}/bun";
      DENO_DIR = "${base}/deno";
      GOPATH = "${base}/go";
      GOMODCACHE = "${base}/go/pkg/mod";
      GOCACHE = "${base}/go-build";
      HOMEBREW_CACHE = "${base}/homebrew";
      UV_CACHE_DIR = "${base}/uv";
      PIP_CACHE_DIR = "${base}/pip";
      GRADLE_USER_HOME = "${base}/gradle";
      DOTNET_CLI_HOME = "${base}/dotnet";
      NUGET_PACKAGES = "${base}/nuget";
      ANDROID_HOME = "${base}/android-sdk";
      ANDROID_USER_HOME = "${base}/android-home";
      UPM_CACHE_ROOT = "${base}/unity-upm";
      UNITY_UPM_CACHE_ROOT = "${base}/unity-upm";
      CCACHE_DIR = "${base}/ccache";
      SCCACHE_DIR = "${base}/sccache";
      CP_HOME_DIR = "${base}/cocoapods";
      BUNDLE_PATH = "${base}/bundler";
      GEM_HOME = "${base}/gem";
      PLAYWRIGHT_BROWSERS_PATH = "${base}/playwright";
      ELECTRON_CACHE = "${base}/electron";
      ELECTRON_BUILDER_CACHE = "${base}/electron-builder";
    };

  workDir =
    name: runner:
    if runner.workDir != null || dataDir == null then
      runner.workDir
    else
      "${dataDir}/runners/${name}/_work";

  setup =
    name: runner:
    let
      user = lib.escapeShellArg (owner runner);
      group =
        if runner.group == null then ''"$(/usr/bin/id -gn ${user})"'' else lib.escapeShellArg runner.group;
      work = workDir name runner;
      dirs = [
        "runners/${name}/tmp"
        "runners/${name}/logs"
      ]
      ++ lib.optional (lib.hasPrefix "${dataDir}/" work) (lib.removePrefix "${dataDir}/" work)
      ++ lib.attrValues (caches runner);
    in
    ''
      ${pkgs.coreutils}/bin/install -d -m 0750 -o ${user} -g ${group} -- ${lib.escapeShellArgs dirs}
    '';
in
{
  options.${namespace}.services.github-runners = {
    enable = lib.mkEnableOption "GitHub Actions runners";
    dataDir = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/Volumes/RunnerData";
      description = "Absolute path to an existing directory for workspaces, temporary files, logs and shared caches.";
    };
    instances = mkOption {
      default = { };
      description = "GitHub Actions runners keyed by instance name.";
      type = types.attrsOf (
        types.submodule (
          { name, ... }: {
            options = {
              enable = mkOption {
                type = types.bool;
                default = true;
                description = "Whether to enable this runner.";
              };
              url = mkOption {
                type = types.str;
                description = "GitHub repository or organization URL.";
              };
              name = mkOption {
                type = types.str;
                default = name;
                description = "Runner name registered with GitHub.";
              };
              user = mkOption {
                type = types.nullOr types.str;
                default = null;
                description = "Service account, or `null` for the managed runner account.";
              };
              group = mkOption {
                type = types.nullOr types.str;
                default = null;
                description = "Service group, or `null` for the primary group.";
              };
              ephemeral = mkOption {
                type = types.bool;
                default = false;
                description = "Whether to register a fresh runner for each job.";
              };
              replace = mkOption {
                type = types.bool;
                default = true;
                description = "Whether to replace a runner registered under the same name.";
              };
              extraLabels = mkOption {
                type = types.listOf types.str;
                default = [ ];
                description = "Additional labels for job selection.";
              };
              extraPackages = mkOption {
                type = types.listOf types.package;
                default = [ ];
                description = "Additional packages on the runner search path.";
              };
              extraEnvironment = mkOption {
                type = types.attrsOf types.str;
                default = { };
                description = "Environment variables that override runner defaults.";
              };
              workDir = mkOption {
                type = types.nullOr types.str;
                default = null;
                description = "Dedicated workspace cleaned on every runner start.";
              };
              tokenFile = mkOption {
                type = types.nullOr types.path;
                default = null;
                description = "Token file, or `null` to use the host secret.";
              };
              secretName = mkOption {
                type = types.str;
                default = "github-runner/${name}.token";
                description = "Host-global secret containing the runner token.";
              };
              serviceOverrides = mkOption {
                type = types.attrs;
                default = { };
                description = "Additional launchd service settings.";
              };
            };
          }
        )
      );
    };
  };

  config = lib.mkIf cfg.enable {
    assertions =
      lib.optional (dataDir != null) {
        assertion = validPath dataDir;
        message = "${namespace}.services.github-runners.dataDir must be an absolute directory below the filesystem root without dot components.";
      }
      ++ lib.mapAttrsToList (name: runner: {
        assertion =
          validComponent name
          && validComponent runner.name
          && validComponent (owner runner)
          && (runner.workDir == null || (validPath runner.workDir && runner.workDir != dataDir));
        message = "GitHub runner ${name} needs single-component names and a dedicated absolute work directory.";
      }) instances;

    services.github-runners = lib.mapAttrs (name: runner: {
      inherit (runner)
        enable
        url
        name
        user
        group
        ephemeral
        replace
        extraLabels
        extraPackages
        ;
      tokenFile = if runner.tokenFile != null then runner.tokenFile else files.${runner.secretName}.path;
      workDir = workDir name runner;
      extraEnvironment =
        lib.optionalAttrs (dataDir != null) (
          lib.mapAttrs (_: path: "${dataDir}/${path}") (caches runner // { TMPDIR = "runners/${name}/tmp"; })
        )
        // runner.extraEnvironment;
      inherit (runner) serviceOverrides;
    }) instances;

    # Ensure standard macOS system tools (xcodebuild, xcrun, arch, codesign, etc.)
    # remain reachable on PATH, and keep launchd logs off /Volumes/* where
    # macOS xpcproxy denies file-write-create.
    launchd.daemons = lib.mapAttrs' (
      name: _:
      lib.nameValuePair "github-runner-${name}" (
        {
          path = [
            "/usr/bin"
            "/bin"
            "/usr/sbin"
            "/sbin"
          ];
        }
        // lib.optionalAttrs (dataDir != null && !lib.hasPrefix "/Volumes/" dataDir) {
          serviceConfig = {
            StandardOutPath = lib.mkForce "${dataDir}/runners/${name}/logs/stdout.log";
            StandardErrorPath = lib.mkForce "${dataDir}/runners/${name}/logs/stderr.log";
          };
        }
      )
    ) instances;

    # Run after account creation, before launchd opens the log files.
    system.activationScripts.launchd.text = lib.mkIf (dataDir != null && instances != { }) (
      lib.mkBefore ''
        if [ -d ${lib.escapeShellArg dataDir} ]; then
          (
            cd -- ${lib.escapeShellArg dataDir} || exit 1
            ${lib.optionalString (lib.hasPrefix "/Volumes/" dataDir) ''
              # An empty mount point can remain behind after ejecting a disk.
              if [ "$(/usr/bin/stat -f %d .)" = "$(/usr/bin/stat -f %d /Volumes)" ]; then
                exit 0
              fi
            ''}
            ${lib.concatStrings (lib.mapAttrsToList setup instances)}
          )
        fi
      ''
    );
  };
}
