{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.desktop.xdg;
in
{
  options.${namespace}.desktop.xdg = with types; {
    enable = lib.mkEnableOption "XDG user directories and default applications";
    app = {
      audio = mkOption {
        type = listOf str;
        default = [
          "mpv.desktop"
        ];
        description = "Default applications for audio files.";
      };
      browser = mkOption {
        type = listOf str;
        default = [
          "chromium.desktop"
          "google-chrome.desktop"
        ];
        description = "Default applications for web pages and URLs.";
      };
      editor = mkOption {
        type = listOf str;
        default = [
          "dev.zed.Zed.desktop"
          "cursor.desktop"
          "code-insiders.desktop"
          "code.desktop"
        ];
        description = "Default applications for text and source files.";
      };
      image = mkOption {
        type = listOf str;
        default = [
          "org.nomacs.ImageLounge.desktop"
          "imv-dir.desktop"
        ];
        description = "Default applications for images.";
      };
      video = mkOption {
        type = listOf str;
        default = [
          "mpv.desktop"
        ];
        description = "Default applications for videos.";
      };
      mailto = mkOption {
        type = listOf str;
        default = [
          "thunderbird.desktop"
        ];
        description = "Default applications for email links and messages.";
      };
      calendar = mkOption {
        type = listOf str;
        default = [
          "thunderbird.desktop"
        ];
        description = "Default applications for calendar files and links.";
      };
    };
    extraDefaultApplications = mkOption {
      type = attrsOf (listOf str);
      default = { };
      description = "Additional MIME type to desktop entry mappings merged into xdg.mimeApps.defaultApplications.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    home.packages = with pkgs; [
      xdg-utils
      xdg-user-dirs
    ];

    xdg = {
      enable = true;

      userDirs = {
        enable = true;
        createDirectories = true;
      };

      mimeApps = {
        enable = true;
        # See https://developer.mozilla.org/en-US/docs/Web/HTTP/MIME_types/Common_types
        # and https://mimetype.io/all-types. The list is not exhaustive.
        defaultApplications = {
          # audio
          "audio/*" = cfg.app.audio;
          "audio/aac" = cfg.app.audio;
          "audio/flac" = cfg.app.audio;
          # browser
          "text/html" = cfg.app.browser;
          "application/json" = cfg.app.browser;
          "application/ld+json" = cfg.app.browser;
          "application/pdf" = cfg.app.browser;
          "image/svg+xml" = cfg.app.browser;
          "application/xhtml+xml" = cfg.app.browser;
          "application/xml" = cfg.app.browser;
          "application/atom+xml" = cfg.app.browser;
          "application/rdf+xml" = cfg.app.browser;
          "application/rss+xml" = cfg.app.browser;
          "application/x-extension-htm" = cfg.app.browser;
          "application/x-extension-html" = cfg.app.browser;
          "application/x-extension-shtml" = cfg.app.browser;
          "application/x-extension-xhtml" = cfg.app.browser;
          "application/x-extension-xht" = cfg.app.browser;
          "x-scheme-handler/http" = cfg.app.browser;
          "x-scheme-handler/https" = cfg.app.browser;
          "x-scheme-handler/ftp" = cfg.app.browser;
          "x-scheme-handler/chrome" = cfg.app.browser;
          "x-scheme-handler/about" = cfg.app.browser;
          # editor
          "text/css" = cfg.app.editor;
          "text/csv" = cfg.app.editor;
          "text/javascript" = cfg.app.editor;
          "text/markdown" = cfg.app.editor;
          "text/plain" = cfg.app.editor;
          # image
          "image/*" = cfg.app.image;
          "image/avif" = cfg.app.image;
          "image/bmp" = cfg.app.image;
          "image/gif" = cfg.app.image;
          "image/jpeg" = cfg.app.image;
          "image/pjpeg" = cfg.app.image;
          "image/png" = cfg.app.image;
          "image/webp" = cfg.app.image;
          # video
          "video/*" = cfg.app.video;
          "video/mp4" = cfg.app.video;
          "video/webm" = cfg.app.video;
          "video/x-m4v" = cfg.app.video;
          "video/x-matroska" = cfg.app.video; # .mkv
          # mailto
          "x-scheme-handler/mailto" = cfg.app.mailto;
          "x-scheme-handler/mid" = cfg.app.mailto;
          "message/rfc822" = cfg.app.mailto; # https://www.w3.org/Protocols/rfc1341/7_3_Message.html
          # calendar
          "text/calendar" = cfg.app.calendar;
          "application/x-extension-ics" = cfg.app.calendar;
          "x-scheme-handler/webcal" = cfg.app.calendar;
          "x-scheme-handler/webcals" = cfg.app.calendar;
        }
        // cfg.extraDefaultApplications;
      };
    };
  };
}
