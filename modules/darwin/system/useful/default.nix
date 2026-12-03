{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.useful;
in
{
  options.${namespace}.system.useful = {
    enable = lib.mkEnableOption "opinionated macOS defaults";
  };

  config = lib.mkIf cfg.enable {
    system.defaults = {
      LaunchServices = {
        LSQuarantine = false; # No "downloaded from the internet" warning
      };

      NSGlobalDomain = {
        AppleShowAllExtensions = true;
      };

      finder = {
        AppleShowAllFiles = true;
        ShowExternalHardDrivesOnDesktop = false;
        ShowHardDrivesOnDesktop = false;
        ShowMountedServersOnDesktop = false;
        ShowRemovableMediaOnDesktop = false;
      };

      # No .DS_Store files on network or USB volumes
      desktopservices = {
        DSDontWriteNetworkStores = true;
        DSDontWriteUSBStores = true;
      };

      # Keys without a typed nix-darwin option
      CustomUserPreferences = {
        "com.apple.AdLib" = {
          allowApplePersonalizedAdvertising = false;
        };
        "com.apple.TimeMachine".DoNotOfferNewDisksForBackup = true;
        "com.apple.ImageCapture".disableHotPlug = true;
      };
    };
  };
}
