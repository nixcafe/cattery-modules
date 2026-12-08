{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.desktop.dev;
in
{
  options.${namespace}.room.desktop.dev = {
    enable = lib.mkEnableOption "the desktop dev room";
    allDevKit = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to enable every dev-kit module.";
    };
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.desktop.general = mkDefaultEnabled;

      apps = {
        instant-messengers = mkDefaultEnabled;
        code-cursor = mkDefaultEnabled;
        antigravity-hub = mkDefaultEnabled;
        antigravity-ide = mkDefaultEnabled;
        opencode-desktop = mkDefaultEnabled;
        thunderbird = mkDefaultEnabled; # Linux only
        science = mkDefaultEnabled; # Linux only
        video = mkDefaultEnabled; # Linux only
        haruna = mkDefaultEnabled; # Linux only
        iina = mkDefaultEnabled; # Darwin only
      };
      cli-apps = {
        cloudflared = mkDefaultEnabled;
        warp = mkDefaultEnabled; # Linux only
        android = mkDefaultEnabled; # Darwin only

        database = {
          sqlite = mkDefaultEnabled;
        };

        dev-kit = lib.mkIf cfg.allDevKit {
          cpp = mkDefaultEnabled;
          dive = mkDefaultEnabled;
          go = mkDefaultEnabled;
          java = {
            enable = mkDefault true;
            maven = mkDefaultEnabled;
            gradle = mkDefaultEnabled;
          };
          javascript = mkDefaultEnabled;
          lua = mkDefaultEnabled;
          rust = mkDefaultEnabled;
          wasm = mkDefaultEnabled;
        };

        operations = {
          cloud = mkDefaultEnabled // {
            azure = mkDefaultEnabled;
            digitalocean = mkDefaultEnabled;
            gcp = mkDefaultEnabled;
            hetzner = mkDefaultEnabled;
            ibm = mkDefaultEnabled;
            linode = mkDefaultEnabled;
            openstack = mkDefaultEnabled;
            oracle = mkDefaultEnabled;
            vultr = mkDefaultEnabled;
          };
          kubernetes = mkDefaultEnabled;
        };

        security = {
          gnupg = mkDefaultEnabled;
        };

        tool = {
          antigravity-cli = mkDefaultEnabled;
          cursor-cli = mkDefaultEnabled;
          github-copilot-cli = mkDefaultEnabled;
          goose = mkDefaultEnabled;
          kimi-code = mkDefaultEnabled;
          ollama = mkDefaultEnabled;
          qwen-code = mkDefaultEnabled;
        };

        video = {
          visual = mkDefaultEnabled;
          youtube = mkDefaultEnabled;
        };
      };
    };
  };
}
