# cattery

cattery-modules is a flake of reusable modules for NixOS, nix-darwin, and Home Manager.
Every option lives under `cattery`. NixOS-WSL and Proxmox LXC hosts are supported too.

Modules are grouped into rooms. A room is a module that turns on other modules with
`lib.mkDefault`, so you get a working desktop, server, or Mac with one line and can still
change any single module on top of it.

```nix
{
  cattery = {
    user.name = "alice";
    room.desktop.dev.enable = true;

    # Plain definitions win over room defaults.
    desktop.niri.enable = true;
    services.docker.enable = false;
  };
}
```

## Getting started

The fastest way in is the `nix-config` template. It is a purr flake with NixOS, nix-darwin,
and Home Manager hosts that already import cattery:

```bash
nix flake init -t github:nixcafe/develop-templates#nix-config
git init && git add -A
nix flake show
```

To add cattery to a flake you already have, see [Quick Start](/quick-start).

## Flake outputs

| Output | Contents |
|---|---|
| `nixosModules` | `modules/nixos` and `modules/shared`, one attribute per category |
| `darwinModules` | `modules/darwin` and `modules/shared`, one attribute per category |
| `homeModules` | `modules/home`, one attribute per category |
| `lib.cattery` | `module`, `secrets`, and `utils` helpers |
| `formatter` | `nixfmt-tree` |

Each module output has a `default` attribute. It bundles every category together with the
third-party modules cattery builds on, such as agenix, Home Manager, impermanence,
catppuccin, and lanzaboote. Import `default` unless you have a reason to pick categories.

## Where to go next

[Quick Start](/quick-start): Add cattery to NixOS, Home Manager, and nix-darwin, with or without purr.

[Rooms](/rooms): What each room turns on, on every platform, and how rooms build on each other.

[Modules](/modules): Module categories, extraOptions, persistence, platform guards, containers, and macOS modules.

[Secrets](/secrets): agenix secrets with cattery.secrets, secret scopes, and files linked into /etc.

[Impermanence](/impermanence): A root file system that resets on boot, with the state you choose kept on a persistent volume.

[Contributing](/contributing): Module style, option descriptions, tests, and the dev shell tools.
