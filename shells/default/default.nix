{
  inputs,
  pkgs,
  system,
  ...
}:
let
  gitHooks = inputs.self.checks.${system}.git-hooks;

  # Runs the test runner of the checkout from any directory inside it.
  cattery-test = pkgs.writeShellApplication {
    name = "cattery-test";
    runtimeInputs = [ pkgs.git ];
    text = ''
      root=$(git rev-parse --show-toplevel)
      exec "$root/tests/run-tests.sh" "$@"
    '';
  };

  # Read-only drvPath snapshot of a flake that consumes cattery-modules.
  # Uses the nix on PATH so it matches the running daemon.
  cattery-check-config = pkgs.writeShellApplication {
    name = "cattery-check-config";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.git
      pkgs.gnugrep
      pkgs.jq
    ];
    text = builtins.readFile ./cattery-check-config.sh;
  };
in
pkgs.mkShell {
  # nixfmt, deadnix and statix come with the git hooks.
  packages = [
    pkgs.jq
    cattery-test
    cattery-check-config
  ]
  ++ gitHooks.enabledPackages;

  inherit (gitHooks) shellHook;
}
