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
    enable = lib.mkEnableOption "room desktop dev";
    allDevKit = lib.mkEnableOption "enable all dev-kit apps";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.desktop.general = mkDefaultEnabled;

      apps = {
        instant-messengers = mkDefaultEnabled;
        jetbrains = mkDefaultEnabled;
        code-cursor = mkDefaultEnabled;
        antigravity-hub = mkDefaultEnabled;
        antigravity-ide = mkDefaultEnabled;
        opencode-desktop = mkDefaultEnabled;
      };
      cli-apps = {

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

      # linux config
      apps = {
        thunderbird = mkDefaultEnabled;
        science = mkDefaultEnabled;
        video = mkDefaultEnabled;
      };
      cli-apps = {
        cloudflared = mkDefaultEnabled;
        warp = mkDefaultEnabled;
      };

      # darwin config
      apps = {
        iina = mkDefaultEnabled;
      };
      cli-apps = {
        android = mkDefaultEnabled;
      };

    };
  };
}
