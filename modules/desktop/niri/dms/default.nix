{ config, lib, pkgs, inputs, osConfig, myLib, ... }:
let
  cfg = config.programs.dank-material-shell;
  # Qt Quick normally exposes only the current paragraph to the input method,
  # even when the user selects several paragraphs. Keep DMS voice-edit input
  # and replacement ranges in the same document-wide coordinate space.
  voiceEditQt = pkgs.qt6.overrideScope (final: prev: {
    qtdeclarative = prev.qtdeclarative.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./patches/qtquick-full-surrounding-text.patch ];
    });
  });
  jsonFormat = pkgs.formats.json { };
  initialSettings = jsonFormat.generate "dms-settings.json" {
    configVersion = 18;
    clockFormat = "24h";
    cursorSettings = {
      theme = "Bibata-Modern-Ice";
      size = 24;
    };
    currentThemeName = "purple";
    launchPrefix = "systemd-run --user --collect --no-block --";
    # Application themes remain opt-in in the DMS settings UI.
    runDmsMatugenTemplates = false;
    runUserMatugenTemplates = false;
    syncModeWithPortal = false;
  };
  initialSession = jsonFormat.generate "dms-session.json" {
    configVersion = 4;
    isLightMode = false;
    wallpaperPath = "${config.home.homeDirectory}/.background/wallpaper.jpg";
    terminalOverride = "kitty";
  };
  initialQtSettings = pkgs.writeText "qtct.conf" ''
    [Appearance]
    icon_theme=Papirus-Dark
    style=Fusion
  '';
  initialize = pkgs.writeShellApplication {
    name = "dms-initialize";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      settings_dir=${lib.escapeShellArg "${config.xdg.configHome}/DankMaterialShell"}
      state_dir=${lib.escapeShellArg "${config.xdg.stateHome}/DankMaterialShell"}
      fragments_dir=${lib.escapeShellArg "${config.xdg.configHome}/niri/dms"}
      install -d -m 700 "$settings_dir" "$state_dir" "$fragments_dir"
      if [ ! -e "$settings_dir/settings.json" ]; then
        install -m 600 ${initialSettings} "$settings_dir/settings.json"
      fi
      if [ ! -e "$state_dir/session.json" ]; then
        install -m 600 ${initialSession} "$state_dir/session.json"
      fi
      # Qt6 cannot resolve tray/menu icons without an explicit icon theme.
      # Seed both control tools, preserving later edits by the user or DMS.
      for tool in qt5ct qt6ct; do
        qt_dir=${lib.escapeShellArg config.xdg.configHome}/"$tool"
        install -d -m 700 "$qt_dir"
        if [ ! -e "$qt_dir/$tool.conf" ]; then
          install -m 600 ${initialQtSettings} "$qt_dir/$tool.conf"
        fi
      done
      # DMS owns these files and rewrites them from its GUI. Never link them
      # into the read-only Nix store or truncate an existing configuration.
      for name in colors layout alttab binds cursor outputs windowrules wpblur input; do
        if [ ! -e "$fragments_dir/$name.kdl" ]; then
          install -m 600 /dev/null "$fragments_dir/$name.kdl"
        fi
      done
    '';
  };
  # `dms screenshot window` drops alpha and turns CSD shadows/rounded margins
  # black; capture with niri's native RGBA screenshot-window, then open it in
  # Quick Capture's editor via IPC.
  windowCapture = pkgs.writeShellApplication {
    name = "dms-window-capture";
    runtimeInputs = [ pkgs.coreutils pkgs.niri cfg.package ];
    text = ''
      tmp="/tmp/niri_window_capture_$(date +%s%N)_$$.png"
      cleanup() {
        rm -f "$tmp"
      }
      trap cleanup EXIT

      niri msg action screenshot-window --write-to-disk true --path "$tmp" >/dev/null

      prev_size=0
      i=0
      while [ "$i" -lt 60 ]; do
        if [ -s "$tmp" ]; then
          size=$(stat -c %s "$tmp" 2>/dev/null || echo 0)
          if [ "$size" -gt 0 ] && [ "$size" = "$prev_size" ]; then
            break
          fi
          prev_size=$size
        fi
        sleep 0.03
        i=$((i + 1))
      done

      if [ ! -s "$tmp" ]; then
        exit 1
      fi

      dms ipc call quickCapture openImage "$tmp" edit >/dev/null
      # Allow Quick Capture's async cp to finish reading the temp file before cleanup.
      sleep 1
    '';
  };
in
{
  imports = [ inputs.dms.homeModules.dank-material-shell ./plugins.nix ];

  config = lib.mkIf cfg.enable {
    home.pointerCursor = {
      enable = true;
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
      size = 24;
      gtk.enable = true;
      x11.enable = true;
    };

    # Keep GTK on Adwaita: GTK4 indexes the whole Papirus cache at startup,
    # adding ~700ms to every cold launch. Set it explicitly so the dconf
    # icon-theme key read through the portal is overwritten too.
    gtk = {
      enable = true;
      iconTheme = {
        name = "Adwaita";
        package = pkgs.adwaita-icon-theme;
      };
    };

    home.packages = [
      # Qt (qt6ct, including DMS tray icons) still uses Papirus-Dark.
      pkgs.papirus-icon-theme
      pkgs.adw-gtk3
      # CPU recording backend for Quick Capture.
      pkgs.wf-recorder
      windowCapture
    ];

    # Install both Qt control tools, leaving their writable settings to DMS.
    qt = {
      enable = true;
      platformTheme.name = "qtct";
    };
    home.sessionVariables.QT_QPA_PLATFORMTHEME_QT6 = "qt6ct";
    systemd.user.sessionVariables.QT_QPA_PLATFORMTHEME_QT6 = "qt6ct";

    programs.dank-material-shell = {
      # Use nixpkgs for the runtime and the upstream flake for its module.
      package = pkgs.dux-shell;
      quickshell.package =
        if osConfig.my.desktop.input.speech.enable then
          pkgs.quickshell.override { qt6 = voiceEditQt; }
        else
          pkgs.quickshell;
      systemd.enable = true;
      systemd.target = "graphical-session.target";
      enableCalendarEvents = true;
      # Leave settings/session unset: the upstream options create read-only
      # files. Seed writable defaults below so GUI edits survive rebuilds.
    };

    xdg.configFile = {
      "niri/config.kdl".source = ./niri.kdl;
      "niri/outputs.kdl".text = osConfig.my.desktop.outputsConfig;
      "niri/base.kdl".source = myLib.mkRepoSymlink config osConfig.my.configPath ../config.kdl;
      "niri/dms-bindings.kdl".source = ./binds.kdl;
    };

    home.activation.initializeDms = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run ${lib.getExe initialize}
    '';

    systemd.user.services.dms = {
      Unit = {
        After = [ "niri.service" ];
        Requisite = [ "niri.service" ];
      };
      Service = {
        ExecStartPre = lib.getExe initialize;
        Environment = [
          "QT_QPA_PLATFORM=wayland"
          "QT_QPA_PLATFORMTHEME=qt5ct"
          "QT_QPA_PLATFORMTHEME_QT6=qt6ct"
        ];
      };
    };
  };
}
