{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    ;

  cfg = config.${namespace}.apps.yubikey;
in
{
  options.${namespace}.apps.yubikey = {
    enable = mkEnableOption "YubiKey support";
    agent.enable = mkEnableOption "the YubiKey SSH agent";
    touch-detector.enable = mkEnableOption "the YubiKey touch detector";
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      yubikey-manager
      yubikey-personalization
      yubico-piv-tool
      yubioath-flutter
    ];

    services = {
      pcscd.enable = true;
      udev.packages = [ pkgs.yubikey-personalization ];
      yubikey-agent.enable = cfg.agent.enable;
    };
    programs.yubikey-touch-detector.enable = cfg.touch-detector.enable;

    ${namespace}.home.extraOptions = {
      programs.gpg = {
        # Share the card with pcscd instead of claiming it
        scdaemonSettings = {
          disable-ccid = true;
          pcsc-shared = true;
        };
      };

      home.sessionVariables = {
        YKCS11_PROVIDER = "${pkgs.yubico-piv-tool}/lib/libykcs11.so";
      };

      services.ssh-agent = {
        pkcs11Whitelist = [
          "${pkgs.yubico-piv-tool}/lib/*"
        ];
      };
    };
  };

}
