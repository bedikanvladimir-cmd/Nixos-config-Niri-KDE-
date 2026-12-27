{ config, lib, pkgs, niri, noctalia, ... }:

let
  porthole-bin = pkgs.stdenv.mkDerivation {
    pname = "porthole";
    version = "4.0.0";

    src = pkgs.fetchurl {
      url = "https://" + "github.com" + "/SeStudio" + "/porthole/releases" + "/download/v4.0.0/" + "porthole-4.0.0-linux-x86_64.zip";
      hash = "sha256-/ftGpo7IZk/K9nt4IY75xaJwuk9fLBieuBVrJicZNBA=";
    };

    nativeBuildInputs = [ pkgs.unzip ];

    unpackPhase = ''
      unzip $src
    '';

    installPhase = ''
      mkdir -p $out/opt/porthole $out/bin
      cp -r ./* $out/opt/porthole/
      chmod +x $out/opt/porthole/porthole
    '';
  };

  porthole = pkgs.buildFHSEnv {
    name = "porthole";
    targetPkgs = pkgs: with pkgs; [
      porthole-bin
      openssl
      zlib
      libgcc
      libxkbcommon
      wayland
      libGL
      fontconfig
      freetype
      libx11
      libxcursor
      libxi
      libxrandr
    ];
    runScript = "${porthole-bin}/opt/porthole/porthole";
  };
  screenshot-helper = pkgs.stdenv.mkDerivation {
    pname = "kde-material-you-colors-screenshot-helper";
    version = pkgs.kde-material-you-colors.version;
    src = pkgs.kde-material-you-colors.src;
    nativeBuildInputs = with pkgs; [
      cmake
      kdePackages.extra-cmake-modules
      pkg-config
      kdePackages.wrapQtAppsHook
    ];
    buildInputs = with pkgs; [
      kdePackages.qtbase
      kdePackages.libplasma
      kdePackages.kwindowsystem
      kdePackages.kconfig
      kdePackages.kcoreaddons
    ];
  };
  kde-material-you-colors-patched = pkgs.kde-material-you-colors.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      grep -rn 'wClass == "plasmashell"' . -l | xargs -r sed -i 's/const nameMatches = (name == "plasmashell" && wClass == "plasmashell")/const nameMatches = true/g'
    '';
  });

  kde-material-you-colors-kde-only = pkgs.symlinkJoin {
    name = "kde-material-you-colors-kde-only";
    paths = [ kde-material-you-colors-patched ]; # <-- берём пропатченную версию вместо pkgs.kde-material-you-colors
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/kde-material-you-colors \
        --run '[ "$XDG_CURRENT_DESKTOP" != "KDE" ] && exit 0'
    '';
  };
  yamusic-tui = pkgs.buildGoModule rec {
    pname = "yamusic-tui";
    version = "0-unstable-2026-12-10";

    src = pkgs.fetchFromGitHub {
      owner = "DECE2183";
      repo = "yamusic-tui";
      rev = "b8ed95fc18294601eb947b635324d80565b5bda5";
      hash = "sha256-abglOkNdBe4SeA4sv2c9wmyp+3+dSiHNlJZvAbEPq84=";
    };

    nativeBuildInputs = with pkgs; [ pkg-config ];
    buildInputs = with pkgs; [ alsa-lib ];

    vendorHash = "sha256-GI2xgj8ABKTJRuy405D5XUZDFLj5J5sh8QeWVJb33Xo=";
    doCheck = false;
  };
in
{
  imports = [
    ./plasma.nix
    noctalia.homeModules.default
  ];



  services.udiskie = {
    enable = true;
    automount = true;
    notify = true;
    tray = "never";
  };



  # Данные пользователя
  home.username = "Lohotronya";
  home.homeDirectory = "/home/Lohotronya";
  home.stateVersion = "26.11";
  programs.home-manager.enable = true;



  # Управление KDE Plasma
  programs.plasma = {
    enable = true;
    overrideConfig = false;
    configFile = {
      kdeglobals.UiSettings.ColorScheme = "*";
      dolphinrc.UiSettings.ColorScheme = "*";
      katerc.UiSettings.ColorScheme = "*";
    };
  };



  # Пакеты
  home.packages = with pkgs; [
    kde-material-you-colors-kde-only
    klassy
    kde-rounded-corners
    screenshot-helper
    yamusic-tui
    porthole
  ];



  # Отключе настроек niri для kde
  systemd.user.services.notification-sounds.Unit.ConditionEnvironment = "XDG_CURRENT_DESKTOP=niri";
  systemd.user.services.dropterm-autohide.Unit.ConditionEnvironment = "XDG_CURRENT_DESKTOP=niri";
  systemd.user.services.noctalia.Unit.ConditionEnvironment = "XDG_CURRENT_DESKTOP=niri";



  # Настройка Stylix
  gtk = {
    enable = true;
    gtk2.enable = false;
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme.override { color = "red"; };
    };
  };




  # Красивый и быстрый промпт Starship
  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$nix_shell$character";
      directory = {
        style = "bold red";
        truncation_length = 3;
      };
      character = {
        success_symbol = "[❯](bold red)";
        error_symbol = "[❯](bold yellow)";
      };
      nix_shell = {
        symbol = "❄️ ";
        format = "via [$symbol$state]($style) ";
      };
    };
  };

  # Файловый менеджер yazi
  programs.yazi = {
    enable = true;
    enableZshIntegration = true;
    shellWrapperName = "y"; # запуск по команде 'y' с переходом в выбранную папку после выхода
  };



  # Умная навигация, поиск, красивый ls и подсветка кода
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };
  programs.eza = {
    enable = true;
    enableZshIntegration = true;
    icons = "auto";
    git = true;
  };
  programs.bat = {
    enable = true;
  };



  # Системный монитор btop и аудиовизуализатор cava
  programs.btop = {
    enable = true;
    settings = {
      theme_background = false;
      vim_keys = true;
      rounded_corners = true;
    };
  };
  programs.cava = {
    enable = true;
    settings = {
      general.framerate = 60;
      color = {
        gradient = 1;
        gradient_count = 2;
        gradient_color_1 = "'#7f2525'";
        gradient_color_2 = "'#ff4a4a'";
      };
    };
  };



  # kitty
  programs.kitty = {
    enable = true;
    settings = {
      window_padding_width = 12;
      hide_window_decorations = "yes";
      confirm_os_window_close = 0;
      background_opacity = lib.mkForce "0.72";
      background_blur = 1;
    };
    keybindings = {
      "ctrl+tab" = "send_text all \\x1b[23~";
      "ctrl+shift+tab" = "send_text all \\x1b[24~";
    };
  };



  # Автоудаление бэкапа Niri
  home.activation.cleanNiriBackup = lib.hm.dag.entryBefore [ "checkFilesChanged" ] ''
    rm -f "$HOME/.config/niri/config.kdl.backup"
  '';



  # Блюр и прозрачность
  home.activation.niriBlur = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    CONF="$HOME/.config/niri/config.kdl"
    if [ -L "$CONF" ]; then
      TARGET=$(readlink -f "$CONF")
      rm -f "$CONF"
      cp "$TARGET" "$CONF"
      chmod 644 "$CONF"
    fi
    if [ -f "$CONF" ]; then
      sed -i '/\/\/ --- NIRI-BLUR ---/,$d' "$CONF"
      cat << 'EOF' >> "$CONF"

// --- NIRI-BLUR ---
blur {
  passes 4
  offset 4.0
  noise 0.02
  saturation 1.15
}
window-rule {
  match is-active=false
  background-effect {
    blur true
  }
}
window-rule {
  match app-id="^(kitty|dropterm)$"
  background-effect {
    blur true
  }
}
EOF
    fi
  '';



  # Отключение Stylix для KDE
  stylix.targets.kde.enable = false;



  # Оболочка Noctalia
  programs.noctalia = {
    enable = true;
    systemd.enable = true;
  };



  systemd.user.services.niri-session-restore = {
    Unit = {
      Description = "Save and restore Niri session windows and workspaces";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
      ConditionEnvironment = "XDG_CURRENT_DESKTOP=niri";
    };
    Service = {
      ExecStart = pkgs.writeShellScript "niri-session-manager" ''
        STATE_FILE="$HOME/.local/state/niri-session.json"
        mkdir -p "$(dirname "$STATE_FILE")"

        # 1. ВОССТАНОВЛЕНИЕ ПРИ ВХОДЕ
        if [ -f "$STATE_FILE" ]; then
          sleep 1.2 # даём Niri и Noctalia полностью подняться
          ${pkgs.jq}/bin/jq -c '.[]' "$STATE_FILE" | while read -r item; do
            APP_ID=$(echo "$item" | ${pkgs.jq}/bin/jq -r '.app_id')
            WS_IDX=$(echo "$item" | ${pkgs.jq}/bin/jq -r '.ws_idx')

            # Переключаемся на нужный стол и запускаем программу
            ${pkgs.niri}/bin/niri msg action focus-workspace "$WS_IDX"
            case "$APP_ID" in
              "vivaldi-stable") vivaldi & ;;
              "kitty") kitty & ;;
              "org.kde.kate") kate & ;;
              "org.kde.dolphin") dolphin & ;;
              "vesktop") vesktop & ;;
              "discord") discord & ;;
              "steam") steam & ;;
              "yamusic") kitty --class yamusic yamusic-tui & ;;
            esac
            sleep 0.7 # пауза, чтобы окно успело привязаться к текущему рабочему столу
          done
          # Возвращаем фокус на 1-й рабочий стол после раскладки
          ${pkgs.niri}/bin/niri msg action focus-workspace 1
        fi

        # 2. ФОНОВОЕ СОХРАНЕНИЕ КАЖДЫЕ 5 СЕКУНД
        while true; do
          sleep 5
          # Получаем соответствие id рабочего стола -> его порядковый номер (1, 2, 3...)
          WS_MAP=$(${pkgs.niri}/bin/niri msg -j workspaces | ${pkgs.jq}/bin/jq 'map({(.id | tostring): .idx}) | add // {}')
          # Сохраняем список открытых окон (исключая плавающий dropterm), отсортированный по столам и колонкам
          ${pkgs.niri}/bin/niri msg -j windows | ${pkgs.jq}/bin/jq --argjson ws "$WS_MAP" '
            [ .[]
              | select(.app_id != null and .app_id != "dropterm" and .is_floating == false)

              | { app_id: .app_id, ws_idx: ($ws[(.workspace_id | tostring)] // 1), col: (.layout.pos_in_scrolling_layout[0] // 0) }
            ]
            | sort_by(.ws_idx, .col)
          ' > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
        done
      '';
      Restart = "always";
      RestartSec = 2;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };



    # Фоновая озвучка переключения рабочих столов Niri
  systemd.user.services.notification-sounds = {
    Unit = {
      Description = "Play custom DOOM sound on desktop notifications";
      After = [ "graphical-session.target" "pipewire.service" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = pkgs.writeShellScript "notification-sounds" ''
        ${pkgs.dbus}/bin/dbus-monitor "interface='org.freedesktop.Notifications',member='Notify'" | while read -r line; do
          if [[ "$line" == *"member=Notify"* ]]; then
            ${pkgs.pipewire}/bin/pw-play --volume=0.7 "$HOME/.local/share/sounds/custom/notify.wav" &
          fi
        done
      '';
      Restart = "always";
      RestartSec = 2;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  systemd.user.services.dropterm-autohide = {
    Unit = {
      Description = "Auto-hide dropterm when focus is lost";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = pkgs.writeShellScript "dropterm-autohide" ''
        ${pkgs.niri}/bin/niri msg -j event-stream | ${pkgs.jq}/bin/jq --unbuffered -r 'select(has("WindowFocusChanged")) | (.WindowFocusChanged.id // "none")' | while read -r FID; do
          DROP_INFO=$(${pkgs.niri}/bin/niri msg -j windows | ${pkgs.jq}/bin/jq -r '.[] | select(.app_id == "dropterm") | "\(.id) \(.is_focused)"')
          if [ -n "$DROP_INFO" ]; then
            DROP_ID=$(echo "$DROP_INFO" | awk '{print $1}')
            IS_FOCUSED=$(echo "$DROP_INFO" | awk '{print $2}')
            if [ "$IS_FOCUSED" = "false" ] && [ "$FID" != "$DROP_ID" ]; then
              ${pkgs.niri}/bin/niri msg action close-window --id "$DROP_ID"
            fi
          fi
        done
      '';
      Restart = "always";
      RestartSec = 1;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };



  # Tmux
  programs.tmux = {
    enable = true;
    mouse = true;
    historyLimit = 50000;
    extraConfig = ''
      # Убираем нижний бар, но если открыто больше 1 вкладки — показываем аккуратную строку вкладок сверху!
      set -g status-position top
      set -g status-style "bg=default,fg=#a1a1aa"
      set -g window-status-current-style "bg=#ff4a4a,fg=#000000,bold"
      set -g window-status-format " #I:#W "
      set -g window-status-current-format " #I:#W "
      set -g status-left ""
      set -g status-right ""
      # Автоматически скрывать панель вкладок, когда открыта всего 1 вкладка, и показывать, когда их 2+
      set-hook -g window-linked 'if -F "#{==:#{session_windows},1}" "set status off" "set status on"'
      set-hook -g window-unlinked 'if -F "#{==:#{session_windows},1}" "set status off" "set status on"'
      set -g status off

      # Удобные горячие клавиши для вкладок без префикса Ctrl+B:
      bind -n C-t new-window -c "#{pane_current_path}"
      bind -n F11 next-window
      bind -n F12 previous-window
      bind -n PageUp copy-mode -u
      unbind -n MouseDown3Pane
      unbind -n M-MouseDown3Pane

    '';
  };



    # Настройка темы, стиля и иконок для Dolphin и всех Qt6-программ в Niri
  xdg.configFile."qt6ct/qt6ct.conf".text = ''
    [Appearance]
    color_scheme_path=/home/Lohotronya/.config/qt6ct/colors/stylix-red.conf
    custom_palette=true
    icon_theme=Papirus-Dark
    standard_dialogs=xdgdesktopportal
    style=Fusion
  '';
  xdg.configFile."qt6ct/colors/stylix-red.conf".text = ''
    [ColorScheme]
    active_colors=#ffe4e4e7, #ff141417, #ff27272a, #ff1c1c20, #ff09090b, #ff1d1d21, #ffe4e4e7, #ffffffff, #ffe4e4e7, #ff0e0e11, #ff141417, #ff09090b, #ffff4a4a, #ff09090b, #ffa1a1aa, #ffd4d4d8, #ff18181c, #ff09090b, #ff1d1d21, #ffe4e4e7, #80a1a1aa
    disabled_colors=#ff71717a, #ff141417, #ff27272a, #ff1c1c20, #ff09090b, #ff1d1d21, #ff71717a, #ffffffff, #ff71717a, #ff0e0e11, #ff141417, #ff09090b, #ff3f3f46, #ff71717a, #ff71717a, #ff71717a, #ff18181c, #ff09090b, #ff1d1d21, #ff71717a, #8071717a
    inactive_colors=#ffa1a1aa, #ff141417, #ff27272a, #ff1c1c20, #ff09090b, #ff1d1d21, #ffa1a1aa, #ffffffff, #ffa1a1aa, #ff0e0e11, #ff141417, #ff09090b, #ff7f2525, #ffe4e4e7, #ffa1a1aa, #ffd4d4d8, #ff18181c, #ff09090b, #ff1d1d21, #ffe4e4e7, #80a1a1aa
  '';



  # Конфиг Niri
  programs.niri = {
    package = pkgs.niri;
    settings = with config.lib.stylix.colors.withHashtag; {
      gestures = {
        hot-corners = {
          enable = false;
        };
      };
      workspaces = {
        "ws1" = {};
        "ws2" = {};
        "ws3" = {};
        "ws4" = {};
      };

      prefer-no-csd = true;
      overview = {
        zoom = 0.55;
        backdrop-color = base00;
      };
      hotkey-overlay.skip-at-startup = true;
      # Отрисовка композитора на встройке AMD
      debug."render-drm-device" = "/dev/dri/renderD129";
    environment = {
      XDG_CURRENT_DESKTOP = "niri";
      QT_QPA_PLATFORM = "wayland";
      QT_QPA_PLATFORMTHEME = "qt6ct";
      ELECTRON_OZONE_PLATFORM_HINT = "auto";
    };
      input = {
        keyboard.xkb = {
          layout = "us,ru";
          options = "grp:alt_shift_toggle";
        };
        touchpad = {
          tap = true;
          natural-scroll = true;
        };
      };
      layout = {
        background-color = "#050506";
        gaps = 15;
        center-focused-column = "never";
        preset-column-widths = [
          { proportion = 0.5; }
          { proportion = 0.9; }
        ];
        default-column-width.proportion = 0.5;
        # Выключаем сплошной прямоугольник focus-ring, чтобы не красил прозрачные окна изнутри
        focus-ring.enable = false;
        # Включаем настоящую рамку по контуру окна (она не заливает фон прозрачного окна)
        border = {
          enable = false;
        };
      };
      animations = {
        slowdown = 0.9;
        window-movement = {
          kind.spring = {
            damping-ratio = 0.85;
            stiffness = 700;
            epsilon = 0.0001;
          };
        };
        window-open = {
          kind.easing = {
            duration-ms = 300;
            curve = "ease-out-cubic";
          };
          custom-shader = ''
            vec4 open_color(vec3 coords_geo, vec3 size_geo) {
              if (coords_geo.x < 0.0 || coords_geo.x > 1.0 || coords_geo.y < 0.0 || coords_geo.y > 1.0) {
                return vec4(0.0);
              }
              float progress = niri_clamped_progress;
              vec2 shifted = coords_geo.xy - vec2(0.0, (1.0 - progress) * -1.0);
              if (shifted.y < 0.0 || shifted.y > 1.0) {
                return vec4(0.0);
              }
              vec3 coords_tex = niri_geo_to_tex * vec3(shifted, 1.0);
              return texture2D(niri_tex, coords_tex.st) * progress;
            }
          '';
        };
        window-close = {
          kind.easing = {
            duration-ms = 300;
            curve = "ease-out-quad";
          };
          custom-shader = ''
            vec4 close_color(vec3 coords_geo, vec3 size_geo) {
              float progress = 1.0 - niri_clamped_progress;
              vec2 shifted = coords_geo.xy - vec2(0.0, (1.0 - progress) * -1.0);
              if (shifted.y < 0.0 || shifted.y > 1.0) {
                return vec4(0.0);
              }
              vec3 coords_tex = niri_geo_to_tex * vec3(shifted, 1.0);
              return texture2D(niri_tex, coords_tex.st) * progress;
            }
          '';
        };
      };
      window-rules = [
        {
          geometry-corner-radius = let r = 16.0; in {
            top-left = r;
            top-right = r;
            bottom-left = r;
            bottom-right = r;
          };
          clip-to-geometry = true;
          draw-border-with-background = false; # <-- запрещает Niri красить фон под полупрозрачными окнами!
        }

        {
          matches = [{ app-id = "dropterm"; }];
          open-floating = true;
          default-column-width.proportion = 0.85;
          default-window-height.proportion = 0.55;
          default-floating-position = {
            x = 0;
            y = -70;
            relative-to = "top";
          };
          geometry-corner-radius = {
            top-left = 4.0;
            top-right = 4.0;
            bottom-left = 16.0;
            bottom-right = 16.0;
          };
          border = {
            enable = false;
          };
        }
        {
          matches = [{ is-active = false; }];
          opacity = 0.92;
        }
        {
          matches = [
            { app-id = "org.kde.polkit-kde-authentication-agent-1"; }
            { title = "Картинка в картинке"; }
          ];
          open-floating = true;
        }
      ];
      spawn-at-startup = [
        { command = [ "dbus-update-activation-environment" "--systemd" "WAYLAND_DISPLAY" "XDG_CURRENT_DESKTOP" "NIRI_SOCKET" "QT_QPA_PLATFORMTHEME" "PAM_KWALLET5_LOGIN" ]; }
        { command = [ "sh" "-c" "${pkgs.kdePackages.kwallet}/bin/kwalletd6 & sleep 0.3 && ${pkgs.kdePackages.kwallet-pam}/libexec/pam_kwallet_init" ]; }
        { command = [ "${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1" ]; }
        { command = [ "kdeconnectd" ]; }
      ];
      binds = with config.lib.niri.actions; {
        "Mod+Return".action.spawn = "kitty";
        "Mod+Q".action.spawn = [
          "sh" "-c"
          ''
            WIN_ID=$(niri msg -j windows | ${pkgs.jq}/bin/jq -r '.[] | select(.app_id == "dropterm") | .id')
            if [ -n "$WIN_ID" ]; then
              niri msg action close-window --id "$WIN_ID"
            else
              kitty --class dropterm tmux new-session -A -s dropterm &
            fi
          ''
        ];
        "Mod+E".action.spawn = [ "env" "QT_QPA_PLATFORMTHEME=qt6ct" "dolphin" ];
        "Mod+Space".action.spawn = [ "noctalia" "msg" "panel-toggle" "launcher" ];
        "Mod+V".action.spawn = [ "noctalia" "msg" "panel-toggle" "clipboard" ];
        "Mod+L".action.spawn = [ "noctalia" "msg" "session" "lock" ];

        "Mod+C".action.toggle-overview = {};
        "Mod+Shift+Q".action.close-window = {};
        "Mod+Z".action.maximize-column = {};
        "Mod+G".action.toggle-window-floating = {};
        "Mod+R".action.switch-preset-column-width = {};
        "Mod+D".action.focus-column-right = {};

        "Mod+A".action.focus-column-left = {};
        "Mod+Left".action.focus-column-left = {};
        "Mod+Right".action.focus-column-right = {};
        "Mod+W".action.focus-window-up = {};
        "Mod+S".action.focus-window-down = {};

        "Mod+Shift+A".action.move-column-left = {};
        "Mod+Shift+D".action.move-column-right = {};
        "Mod+Shift+W".action.move-window-up = {};
        "Mod+Shift+S".action.move-window-down = {};

        "Ctrl+F1".action.focus-workspace = 1;
        "Ctrl+F2".action.focus-workspace = 2;
        "Ctrl+F3".action.focus-workspace = 3;
        "Ctrl+F4".action.focus-workspace = 4;
        "Mod+Ctrl+S".action.focus-workspace-down = {};
        "Mod+Ctrl+W".action.focus-workspace-up = {};

        # --- Складывание окон в стопку карт (вкладки) и колонки ---
        "Mod+T".action.toggle-column-tabbed-display = {};
        "Mod+Ctrl+A".action.consume-or-expel-window-left = {};
        "Mod+Ctrl+D".action.consume-or-expel-window-right = {};

        "Mod+B".action.spawn = "vivaldi";
        "Mod+M".action.spawn = [ "kitty" "--class" "yamusic" "yamusic-tui" ];

        # --- Управление высотой окон и мониторами ---
        "Mod+F".action.fullscreen-window = {};
        "Mod+Shift+R".action.switch-preset-window-height = {};
        "Mod+Minus".action.set-column-width = "-10%";
        "Mod+Equal".action.set-column-width = "+10%";

        # --- Перенос окон между рабочими столами ---
        "Mod+Ctrl+Shift+S".action.move-column-to-workspace-down = {};
        "Mod+Ctrl+Shift+W".action.move-column-to-workspace-up = {};
        "Ctrl+Shift+F1".action.move-column-to-workspace = 1;
        "Ctrl+Shift+F2".action.move-column-to-workspace = 2;
        "Ctrl+Shift+F3".action.move-column-to-workspace = 3;
        "Ctrl+Shift+F4".action.move-column-to-workspace = 4;

        # --- Скриншоты с сохранением в файл и встроенная шторка Niri ---
        #"Ctrl+Print".action.screenshot = {};
        #"Alt+Print".action.screenshot-window = {};
        "Print".action.spawn = [
          "sh" "-c"
          "wayfreeze --after-freeze-cmd 'grim -g \"$(slurp -d -b 00000080 -c ff4a4aFF -s ff4a4a22)\" - | wl-copy && pw-play --volume=0.65 ~/.local/share/sounds/custom/screenshot.wav; pkill -x wayfreeze'"
        ];
        "Shift+Print".action.spawn = [
          "sh" "-c"
          "wayfreeze --after-freeze-cmd 'grim -t ppm -g \"$(slurp -d -b 00000080 -c ff4a4aFF -s ff4a4a22)\" - > /tmp/satty_snap.ppm && pkill -x wayfreeze && pw-play --volume=0.65 ~/.local/share/sounds/custom/screenshot.wav & satty -f /tmp/satty_snap.ppm --copy-command=wl-copy --actions-on-enter=save-to-clipboard,exit && rm -f /tmp/satty_snap.ppm'"
        ];
        "Alt+Print".action.spawn = [
          "sh" "-c"
          "grim - | wl-copy && pw-play --volume=0.65 ~/.local/share/sounds/custom/screenshot.wav"
        ];

        "XF86AudioRaiseVolume".action.spawn = [ "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%+" ];
        "XF86AudioLowerVolume".action.spawn = [ "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%-" ];
        "XF86AudioMute".action.spawn = [ "wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle" ];
        "XF86MonBrightnessUp".action.spawn = [ "brightnessctl" "set" "+5%" ];
        "XF86MonBrightnessDown".action.spawn = [ "brightnessctl" "set" "5%-" ];
        "XF86AudioPlay".action.spawn = [ "playerctl" "play-pause" ];
        "XF86AudioNext".action.spawn = [ "playerctl" "next" ];
        "XF86AudioPrev".action.spawn = [ "playerctl" "previous" ];

        #"Mod+Shift+E".action.quit = {};
        "Mod+Shift+E".action.spawn = [ "noctalia" "msg" "panel-toggle" "session" ];

      };
    };
  };
}
