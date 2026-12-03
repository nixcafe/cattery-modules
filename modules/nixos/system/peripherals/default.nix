{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.peripherals;
in
{
  options.${namespace}.system.peripherals = {
    enable = lib.mkEnableOption "printing, sound and Bluetooth support";
  };

  config = lib.mkIf cfg.enable {
    services = {
      # Printing through CUPS
      printing.enable = true;

      # Sound
      pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        # See https://github.com/fufexan/nix-gaming#pipewire-low-latency
        lowLatency.enable = true;
      };

      # Bluetooth
      blueman.enable = true;

      # Location services
      geoclue2.enable = true;
    };
    security.rtkit.enable = true;

    hardware = {
      bluetooth.enable = true;
      # 32-bit graphics drivers
      graphics.enable32Bit = true;
    };
  };

}
