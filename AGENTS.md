# AGENTS.md

Engineering notes for cattery-modules, the nixcafe flake that provides the `cattery` module namespace for NixOS, Home Manager and nix-darwin.

- Repository: https://github.com/nixcafe/cattery-modules
- FlakeHub: https://flakehub.com/flake/nixcafe/cattery-modules
- Built with `purr.lib.mkFlake` (`namespace = "cattery"`, `bundleModules = true`)

## Repository layout

```
flake.nix            # Inputs and the purr.lib.mkFlake call, extraModules and the nixfmt-tree formatter
modules/
  nixos/             # NixOS modules
  darwin/            # nix-darwin modules
  shared/            # Modules imported by both NixOS and nix-darwin
  home/              # Home Manager modules
lib/
  module/            # mkDefaultEnabled
  secrets/           # agenix option builders (mkAppSecretsOption, mkHomeAppSecretsOption, ...)
  utils/             # getRootDomain, escapeSystemdPath
checks/
  git-hooks/         # Pre-commit hooks: nixfmt, deadnix, statix
  unit-tests/        # Runs tests/unit
  module-eval/       # Runs tests/integration
shells/default/      # Dev shell with the linters, cattery-test and cattery-check-config
tests/
  runner.nix         # Assertion helpers
  helpers.nix        # evalNixos, evalDarwin, evalHome
  check.nix          # Builds a check derivation from a set of suite directories
  run-tests.sh       # Per-test runner with a grep -E filter
  unit/              # Suites for lib.cattery
  integration/       # Suites that evaluate real configurations
```

## Flake outputs

- `nixosModules` comes from `modules/nixos` and `modules/shared`. `darwinModules` comes from `modules/darwin` and `modules/shared`. `homeModules` comes from `modules/home`.
- purr exports one attribute per top-level directory of a module tree, so the outputs are flat: `homeModules.apps`, `homeModules.cli-apps`, `nixosModules.services` and so on. There is no deeper nesting.
- `homeModules` uses the categories `apps`, `cli-apps`, `desktop`, `room`, `secrets`, `services`, `system` and `user`, the same names as the system outputs. A home module for one platform guards its `config` with `pkgs.stdenv.hostPlatform.isLinux` or `isDarwin` instead of living in a separate tree.
- `default` bundles every category plus the third-party modules listed in `extraModules` in `flake.nix`.
- `lib.cattery` exposes `module`, `secrets` and `utils`. Inside modules the same helpers are available as `lib.${namespace}`.
- `formatter` is `pkgs.nixfmt-tree`, set inline through `outputsBuilder`.

## Module style

Modules follow the nixpkgs style. Every module declares `options.${namespace}.<path>` and a `config` guarded by `lib.mkIf cfg.enable`. There are no module generators or wrapper builders. Write the `options` and `config` blocks out in full.

- Enable options use `lib.mkEnableOption "<noun phrase>"`. `mkEnableOption` adds "Whether to enable" and the final period itself, so the argument is a bare noun phrase such as `"the GnuPG agent"` or `"Zoom"`.
- Every other boolean, including enable options with a non-false default, uses `lib.mkOption { type = lib.types.bool; default = ...; description = "Whether to ... ."; }`. Never extend `mkEnableOption` with `// { ... }`.
- `persistence` options default to `true` and read "Whether to persist the state of this module with impermanence.". They add paths to `cattery.system.impermanence`.
- `extraOptions` is merged into the wrapped upstream option with `lib.mkMerge [ { ... } cfg.extraOptions ]`, never with `//`. Its description reads ``"Additional options merged into `<upstream option>`."``. Use `lib.recursiveUpdate` only for plain attrsets that are not module definitions, such as data passed to `pkgs.formats`.
- Other descriptions are short factual phrases that end with a period. Reference options with `{option}`, files with `{file}`, commands with `{command}` and man pages with `{manpage}`.
- Keep descriptions and comments in plain ASCII prose. No semicolons in prose, no em or en dashes, no curly quotes, and no counts of files or tests that go stale.
- Rooms enable their members with `lib.${namespace}.module.mkDefaultEnabled` or `lib.mkDefault`, so user definitions always win. Home Manager rooms mark platform-specific members with a `# Linux only` or `# Darwin only` comment.
- Use `pkgs.stdenv.hostPlatform.isLinux` and `pkgs.stdenv.hostPlatform.system`. The short `pkgs.stdenv.isLinux` form emits deprecation warnings during `nix flake check`.

### The `system` argument

- `checks/` and `shells/` receive `system` from purr as a function argument and use it directly, for example `inputs.git-hooks.lib.${system}`.
- `modules/` never take `system` as an argument. They read `pkgs.stdenv.hostPlatform.system`, for example `inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default`.

## Secrets

`lib.cattery.secrets` builds agenix options. A service declares its secrets in a `secrets/default.nix` next to the service module:

- `mkAppSecretsOption` for NixOS and nix-darwin services. It defaults to the `hosts-global` scope and `root` ownership.
- `mkHomeAppSecretsOption` for Home Manager programs. It defaults to the `hosts-user` scope.

Both return an option whose `secretMappingFiles` is assigned to `cattery.secrets`, which turns it into `age.secrets`. `cattery.secrets.hosts` holds the secrets of the current host and `cattery.secrets.shared` the secrets shared by all hosts.

## Shared, NixOS-only and nix-darwin modules

- `modules/shared/home` declares `cattery.home.extraOptions`. On a host that imports the Home Manager module it becomes `home-manager.users.<cattery.user.name>` through `mkAliasDefinitions`. Hosts without Home Manager still evaluate.
- `modules/shared/nix` sets up flakes, garbage collection, store optimisation and the `beans` registry entry with `nix.registry.beans.to`, which points at `github:nixcafe/develop-templates`. The template repository is not a flake input.
- `modules/nixos/containers` declares `cattery.containers.<name>`. By default a container imports `hostModules.modules` (`inputs.self.nixosModules.default`) and lists `inputs.self.nixosModules.containers` in `disabledModules`, so containers cannot nest.
- `modules/darwin/system/power` wraps the nix-darwin `power` options. Unset (`null`) values are not passed on, so `extraOptions` can define them.
- nix-darwin cannot be run on Linux, so check every nix-darwin option name and type against the locked `darwin` input in the Nix store and assert the evaluated values in `tests/integration/test-darwin.nix`.
- Shared services that run as launchd daemons on Darwin (`wg-quick`, `sing-box`) set `command`, which waits for the Nix store volume, put store paths on `PATH` through `path` and log to `/var/log/<name>.log`.

## Rooms

Rooms live in `modules/{nixos,darwin,home}/room`. NixOS and Home Manager share the names `basis`, `general`, `container`, `server-mini`, `server`, `server.nas`, `desktop.basis`, `desktop.general`, `desktop.dev`, `desktop.game` and `desktop.wsl`. Home Manager also has `room.game`. nix-darwin has `basis`, `desktop.basis`, `desktop.dev` and `server`. Both `desktop.basis` and `server` inherit from `basis` (Nix, OpenSSH client and `ulimit`), with `desktop.basis` adding Homebrew, Touch ID for sudo, macOS defaults and fonts, and `server` adding OpenSSH server and `system.power` for a headless Mac.

The Home Manager `room.desktop.dev` does not enable JetBrains IDEs or the `cli-apps.dev-kit` toolchains. Users opt in with `cattery.apps.jetbrains.enable` and `cattery.room.desktop.dev.allDevKit`.

## Tests and checks

- `tests/unit/test-*.nix` cover `lib.cattery` and run as `checks.<system>.unit-tests`.
- `tests/integration/test-*.nix` evaluate real NixOS (x86_64-linux), nix-darwin (aarch64-darwin, also from Linux) and Home Manager configurations built from the exported `default` bundles. They run as `checks.<system>.module-eval`.
- New `test-*.nix` files are picked up automatically. Put fixtures under `tests/fixtures`.
- When a test asserts an option description, update the expected string together with the description.

```bash
nix flake check                  # pre-commit hooks, unit-tests and module-eval
./tests/run-tests.sh [pattern]   # live PASS or FAIL per test, pattern is grep -E over "file :: group :: test"
cattery-test [pattern]           # the same runner from the dev shell, from any directory
```

`cattery-check-config <flake-dir> [--diff <baseline.json>]` in the dev shell prints the `drvPath` of every `nixosConfigurations`, `darwinConfigurations`, `homeConfigurations` and `images` output of a consumer flake as sorted JSON. It overrides the `cattery-modules` input with the checkout and passes `--no-write-lock-file`. Compare a run before and after a change to find every affected host and home.

## Linting and formatting

The pre-commit hooks in `checks/git-hooks` run `nixfmt`, `deadnix` and `statix`. `statix.toml` enables every lint, including `repeated_keys`, so group sibling attributes (`xdg = { cache.directories = ...; data.directories = ...; };`) instead of repeating the prefix.

```bash
nix fmt
deadnix --fail .
statix check .
```

`deadnix -L` skips unused lambda arguments that the pre-commit hook still rejects, so run plain `deadnix --fail` as well.

## Git workflow

- Branch from `main` with a `feat/`, `fix/`, `chore/` or `docs/` prefix.
- Write code, comments and commit messages in English.
- Run `nix fmt` and `nix flake check` before pushing. Test configuration changes on a machine with `nixos-rebuild test`, `home-manager switch` or `darwin-rebuild switch`.
- Open a pull request against `main` and fill in the template. CI runs `nix flake check` on every pull request and every push to `main`. A push to `main` publishes a rolling release to FlakeHub.
