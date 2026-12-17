<h1 align="center">cattery-modules</h1>
<p align="center">
  NixOS, Home Manager and nix-darwin modules under one <code>cattery</code> namespace.
  <br />
  <a href="https://cattery.nixcafe.org"><strong>cattery.nixcafe.org</strong></a>
</p>

<p align="center">
  <a href="https://flakehub.com/flake/nixcafe/cattery-modules"><img src="https://img.shields.io/endpoint?url=https://flakehub.com/f/nixcafe/cattery-modules/badge" alt="FlakeHub" /></a>
  <a href="https://github.com/nixcafe/cattery-modules/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-CC0--1.0-brightgreen" alt="License" /></a>
</p>

---

cattery-modules is a flake of reusable modules for NixOS, Home Manager and nix-darwin, with platform support for NixOS-WSL and Proxmox LXC. Every option lives under `cattery`. A room enables a set of modules with `lib.mkDefault`, and every module can also be enabled on its own.

## Quick start

Add the input and import the NixOS bundle:

```nix
# flake.nix
{
  inputs.cattery-modules.url = "https://flakehub.com/f/nixcafe/cattery-modules/*.tar.gz";

  outputs = { nixpkgs, cattery-modules, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [ cattery-modules.nixosModules.default ];
    };
  };
}
```

Then enable a room:

```nix
# configuration.nix
{
  cattery.room.desktop.dev.enable = true;
}
```

Home Manager has its own rooms with the same names. Import `homeModules.default` and enable the room there too:

```nix
# Home Manager configuration, with inputs passed through extraSpecialArgs
{ inputs, ... }:
{
  imports = [ inputs.cattery-modules.homeModules.default ];

  cattery.room.desktop.dev.enable = true;
}
```

On a NixOS or nix-darwin host that also imports Home Manager, `cattery.home.extraOptions` forwards a Home Manager configuration to the primary user (`cattery.user.name`):

```nix
{
  cattery.home.extraOptions = {
    cattery.room.desktop.dev.enable = true;
  };
}
```

## Flake outputs

| Output | Contents |
|---|---|
| `nixosModules` | `modules/nixos` and `modules/shared` |
| `darwinModules` | `modules/darwin` and `modules/shared` |
| `homeModules` | `modules/home` |
| `lib.cattery` | `module`, `secrets` and `utils` helpers |
| `formatter` | `nixfmt-tree` |

Each module output has one attribute per top-level category directory, such as `nixosModules.services` or `homeModules.cli-apps`. The `default` attribute bundles every category together with the third-party modules the flake depends on (agenix, Home Manager, impermanence, catppuccin, lanzaboote and others).

`homeModules` has `apps`, `cli-apps`, `desktop`, `room`, `secrets`, `services`, `system` and `user`, which are the category names `nixosModules` and `darwinModules` use as well. Both system outputs also get `home` and `nix` from `modules/shared`. NixOS adds `containers` and `security`, and nix-darwin adds `brew`. A Home Manager module that only works on one platform checks `pkgs.stdenv.hostPlatform.isLinux` or `isDarwin` in its `config`, so one `homeModules.default` works on both.

## Rooms

Rooms compose with `lib.mkDefault`. Enabling a child room turns on every ancestor room in the graph below, and you can disable or override any individual module on top.

### NixOS

```mermaid
flowchart TD
  basis["room.basis"]
  general["room.general"]
  container["room.container"]
  server_mini["room.server-mini"]
  server["room.server"]
  nas["room.server.nas"]
  desktop_basis["room.desktop.basis"]
  desktop_general["room.desktop.general"]
  desktop_dev["room.desktop.dev"]
  desktop_game["room.desktop.game"]
  desktop_wsl["room.desktop.wsl"]

  basis --> general
  basis --> container
  basis --> server_mini --> server --> nas
  basis --> desktop_basis
  desktop_basis --> desktop_general
  desktop_general --> desktop_dev
  desktop_general --> desktop_game
  desktop_basis --> desktop_wsl
```

| Room | Adds |
|---|---|
| `room.basis` | Nix, OpenSSH, base CLI tools, locale and system defaults |
| `room.general` | EFI boot |
| `room.container` | ACME and container boot |
| `room.server-mini` | ACME, optional `cloud-init` and `qemu-guest` |
| `room.server` | Full server preset on top of `server-mini` |
| `room.server.nas` | Samba, NFS, ZFS, sanoid, syncoid, Beszel, Netdata, iSCSI target |
| `room.desktop.basis` | Automount, Fcitx5, wireless, peripherals, fonts, FIDO2 |
| `room.desktop.general` | EFI boot for desktop hosts |
| `room.desktop.dev` | Docker, VS Code server, YubiKey, Show Me The Key, binfmt |
| `room.desktop.game` | Steam |
| `room.desktop.wsl` | NixOS-WSL integration |

### Home Manager

```mermaid
flowchart TD
  basis["room.basis"]
  general["room.general"]
  container["room.container"]
  server_mini["room.server-mini"]
  game["room.game"]
  server["room.server"]
  nas["room.server.nas"]
  desktop_basis["room.desktop.basis"]
  desktop_general["room.desktop.general"]
  desktop_dev["room.desktop.dev"]
  desktop_game["room.desktop.game"]
  desktop_wsl["room.desktop.wsl"]

  basis --> general
  basis --> container
  basis --> server_mini
  basis --> game
  general --> server
  server_mini --> server
  server --> nas
  general --> desktop_basis
  desktop_basis --> desktop_general
  desktop_general --> desktop_dev
  desktop_general --> desktop_game
  desktop_basis --> desktop_wsl
```

| Room | Adds |
|---|---|
| `room.basis` | Git, Nix tools, GitHub CLI, home-manager, nix-index |
| `room.general` | Shells and everyday CLI tools |
| `room.container` | Starship, acme.sh |
| `room.server-mini` | Starship |
| `room.server` | Combines `general` and `server-mini`, plus acme.sh |
| `room.server.nas` | Disk tools |
| `room.desktop.basis` | Graphics, desktop apps, XDG, `wl-clipboard` (Linux) |
| `room.desktop.general` | WezTerm, VS Code, Zed, browser |
| `room.desktop.dev` | Editors, cloud tools, AI coding tools |
| `room.desktop.game` | Messengers and game launchers |
| `room.desktop.wsl` | WSL desktop preset |
| `room.game` | Standalone game preset (editors, messengers, video, game launchers) |

### nix-darwin

```mermaid
flowchart LR
  basis["room.basis"] --> general["room.general"] --> server["room.server"]
  general --> desktop_basis["room.desktop.basis"] --> desktop_general["room.desktop.general"] --> desktop_dev["room.desktop.dev"]
```

| Room | Adds |
|---|---|
| `room.basis` | Nix, OpenSSH client, `ulimit` |
| `room.general` | Inherits the basis settings |
| `room.desktop.basis` | Homebrew, Touch ID sudo, macOS defaults, fonts |
| `room.desktop.general` | Inherits the desktop basis settings |
| `room.desktop.dev` | FIDO2 |
| `room.server` | OpenSSH server, restart after power failure or freeze, sleep disabled, `caffeinate` running |

Some room members are platform specific. They are enabled on every platform but only take effect where they apply. The Home Manager `room.desktop.dev` leaves out the language toolchains and JetBrains IDEs. Set `cattery.room.desktop.dev.allDevKit = true` for every `cli-apps.dev-kit` module and `cattery.apps.jetbrains.enable = true` for the IDEs.

### GitHub Actions runners on nix-darwin

Enable runners separately from the server room. For example, a Mac with a dedicated runner volume can use this configuration.

```nix
{
  cattery = {
    room.server.enable = true;
    services.github-runners = {
      enable = true;
      dataDir = "/Volumes/RunnerData";
      instances.build.url = "https://github.com/owner/repo";
    };
  };
}
```

By default, `build` reads the host-global agenix secret `github-runner/build.token`. Set `instances.build.secretName` to change the secret name or `instances.build.tokenFile` to use an existing token file.

Mount the volume before activation. If it is absent, mount it and activate again to create the directories. Runners sharing an account share caches. Omit `dataDir` for nix-darwin's standard storage locations. Use a dedicated `workDir` if you override it, since nix-darwin clears it on each runner start.

## Using individual modules

Rooms set their defaults with `lib.mkDefault`, so plain definitions win:

```nix
{
  cattery = {
    room.desktop.dev.enable = true;
    desktop.hyprland.enable = false;
    desktop.niri.enable = true;
    cli-apps.dev-kit.rust.enable = true;
  };
}
```

Modules that wrap an upstream program or service have an `extraOptions` option. It is merged into the upstream option with `lib.mkMerge`, so it accepts anything the upstream module accepts:

```nix
{
  cattery.cli-apps.dev-kit.git.extraOptions = {
    lfs.skipSmudge = true;
  };
}
```

Modules that keep state have a `persistence` option, `true` by default. When `cattery.system.impermanence` is enabled, their paths are added to the impermanence configuration.

## Containers

`cattery.containers.<name>` declares a NixOS container. By default the container imports `nixosModules.default` from this flake (`hostModules.modules`) and disables the `containers` category inside itself, so containers do not nest. Set `hostModules.enable = false` for a container without the cattery modules.

## Nix configuration

`cattery.nix` enables flakes, automatic garbage collection and automatic store optimisation. It also adds the `beans` registry entry for the nixcafe templates:

```bash
nix flake init -t beans#<name>
```

## Development

```bash
nix develop            # nixfmt, deadnix, statix, the pre-commit hooks and the tools below
nix flake check        # pre-commit hooks, unit tests and module evaluation tests
./tests/run-tests.sh   # one PASS or FAIL line per test, optional grep -E filter
nix fmt                # format with nixfmt-tree
```

Inside `nix develop`:

```bash
cattery-test [pattern]                      # tests/run-tests.sh from any directory of the checkout
cattery-check-config <flake-dir> > a.json   # drvPath of every system, home and image of a consumer flake
cattery-check-config <flake-dir> --diff a.json > b.json   # also lists the outputs that changed
```

`cattery-check-config` evaluates the consumer flake with `--override-input cattery-modules path:<checkout>` and `--no-write-lock-file`, so the consumer's `flake.lock` stays untouched. Run it before and after a change to see which hosts and homes it affects.

See [AGENTS.md](AGENTS.md) for the repository layout and conventions.

## Documentation

The module catalog, room details and the secrets guide are at [cattery.nixcafe.org](https://cattery.nixcafe.org).

## License

[CC0 1.0 Universal](LICENSE)
