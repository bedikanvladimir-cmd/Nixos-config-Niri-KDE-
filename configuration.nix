# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

{
  imports =
    [
      ./hardware-configuration.nix
      ./zapret.nix
      ./sddm.nix
    ];



  nix = {
    # Автоочистка старых снимков и дублекатов
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    settings = {
      # Ограничиваем работы CPU при сборке source
      max-jobs = 2;
      cores = 4;
      # Включение команд и Flakes
      experimental-features = [ "nix-command" "flakes" ];
      # Автоочистка старых снимков и дублекатов
      auto-optimise-store = true;
    };
  };



  # Boot
  boot = {
    # Ядро
    kernelPackages = pkgs.linuxPackages_zen;
    # Драйвер синхронизации примитивов Windows NT
    kernelModules = [ "ntsync" ];
    # Параметры загрузчика
    loader = {
      systemd-boot = {
      enable = true;
      configurationLimit = 10;
      };
      grub.enable = false;
      efi.canTouchEfiVariables = false;
      generic-extlinux-compatible.enable = false;
    };
    # Поддержка NTFS
    supportedFilesystems = [ "ntfs" ];
    initrd.kernelModules = [ "amdgpu" ];
    # Plymouth
    plymouth = {
      enable = true;
      theme = lib.mkForce "red_loader";
      themePackages = lib.mkForce (with pkgs; [
        (adi1090x-plymouth-themes.override {
          selected_themes = [ "red_loader" ];
        })
      ]);
    };
    # Параметры запуска
    consoleLogLevel = 0;
    kernelParams = [
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
    ];
    kernel.sysctl = {
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0;
      "vm.max_map_count" = 2147483642;
    };
  };



   # Сжатый swap в оперативной памяти
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };
  # Страховочный swap-файл на диске
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 8 * 1024; # 8 ГБ
    }
  ];




  # Автоматическое копирование свежего ядра и параметров запуска для rEFInd
  system.activationScripts.copyKernelForRefind = ''
    # 1. Копирование ядра NixOS (твой текущий код)
    mkdir -p /boot/EFI/nixos
    cp -f $systemConfig/kernel /boot/EFI/nixos/vmlinuz-nixos.efi
    cp -f $systemConfig/initrd /boot/EFI/nixos/initrd-nixos.img
    echo "\"Boot NixOS\" \"initrd=\\EFI\\nixos\\initrd-nixos.img init=$systemConfig/init $(cat $systemConfig/kernel-params)\"" > /boot/EFI/nixos/refind_linux.conf

    # 2. Генерация черно-красной темы для rEFInd
    THEME_DIR="/boot/EFI/refind/themes/nixos-red"
    mkdir -p "$THEME_DIR/icons"

    # Создаём чистый фон цвета #050506 (1920x1080)
    ${pkgs.imagemagick}/bin/magick -size 1920x1080 xc:"#050506" "$THEME_DIR/background.png"

    # Создаём красную рамку выделения активной ОС (144x144 с скруглением и полупрозрачным фоном)
    ${pkgs.imagemagick}/bin/magick -size 144x144 xc:none \
      -fill "rgba(255,42,42,0.15)" -stroke "#ff2a2a" -strokewidth 3 \
      -draw "roundrectangle 2,2 141,141 18,18" "$THEME_DIR/selection_big.png"

    # Создаём маленькую красную рамку для нижних кнопок (64x64)
    ${pkgs.imagemagick}/bin/magick -size 64x64 xc:none \
      -fill "rgba(255,42,42,0.15)" -stroke "#ff2a2a" -strokewidth 2 \
      -draw "roundrectangle 2,2 61,61 12,12" "$THEME_DIR/selection_small.png"

    # Пишем конфиг темы
    cat << 'EOF' > "$THEME_DIR/theme.conf"
    # Скрываем всё лишнее: рамки, подсказки, стрелки, логотип rEFInd
    hideui singleuser,hints,arrows,badges,editor

    # Фон и выделение
    banner themes/nixos-red/background.png
    banner_scale fillscreen
    selection_big themes/nixos-red/selection_big.png
    selection_small themes/nixos-red/selection_small.png

    # Размеры иконок
    big_icon_size 128
    small_icon_size 48

    # Оставляем только нужные кнопки внизу (перезагрузка и выключение)
    showtools reboot,shutdown

    # Папка с иконками (если не найдёт там, возьмёт стандартные)
    icons_dir themes/nixos-red/icons
    EOF
  '';



  # Монтирование дисков
  fileSystems = {
    "/mnt/Games" = {
      device = "/dev/disk/by-uuid/0E1EB3591EB33913";
      fsType = "ntfs3";
      options = [
        "rw"
        "nosuid"
        "nodev"
        "relatime"
        "uid=1000"
        "gid=100"
        "acl"
        "iocharset=utf8"
        "prealloc"
        "ads"
        "nofail"
      ];
    };
    "/mnt/Windows" = {
      device = "/dev/disk/by-uuid/466E17BD6E17A4A9";
      fsType = "ntfs3";
      options = [
        "rw"
        "nosuid"
        "nodev"
        "relatime"
        "uid=1000"
        "gid=100"
        "acl"
        "iocharset=utf8"
        "prealloc"
        "ads"
        "nofail"
      ];
    };
  };



  # Настройик на уровне железа
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
    };
    # Nvidia GPU
    nvidia = {
      modesetting.enable = true;
      powerManagement.enable = true;
      powerManagement.finegrained = true;
      open = true;
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.production;
      prime = {
        offload = {
          enable = true;
          enableOffloadCmd = true;
        };
        amdgpuBusId = "PCI:6:0:0";
        nvidiaBusId = "PCI:1:0:0";
      };
    };
    # Bluetooth
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
  };



  # Сеть
  networking = {
    hostName = "Nix";
    networkmanager = {
      enable = true;
      wifi.powersave = false;
    };
    enableIPv6 = false;
  };



  # Временная зона
  time.timeZone = "Europe/Moscow";



  # Локале и терминальный шрифт
  i18n.defaultLocale = "ru_RU.UTF-8";
  console = {
    font = "Cyr_a8x16";
  # keyMap = "us";
    useXkbConfig = true; # use xkb.options in tty.
   };
  


  # Пакеты, приложения
  nixpkgs.config.allowUnfree = true;
  environment.variables = {
    EDITOR = "kate";
    VISUAL = "kate";
  };
  environment.systemPackages = with pkgs; [
  (pkgs.symlinkJoin {
    name = "vivaldi-kwallet";
    paths = [ pkgs.vivaldi ];
    buildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
        wrapProgram $out/bin/vivaldi --add-flags "--password-store=kwallet6"
    '';
  })
  vivaldi-ffmpeg-codecs
  vesktop
  fastfetch
  git
  kdePackages.yakuake
  discord
  cava
  brightnessctl
  playerctl
  nirius
  micro
  tree
  btop
  nvtop
  gdu
  python3
  kdePackages.ark
  unzip
  p7zip
  kdePackages.kdenlive
  gphoto2
  darktable
  kdePackages.kio
  kdePackages.kio-fuse
  kdePackages.kio-extras
  kdePackages.kamera
  glib
  parabolic
  pineconemc
  rar
  unrar
  nvd
  # WMblock
  kitty
  xwayland-satellite
  swww
  grim
  slurp
  kdePackages.qt6ct
  (papirus-icon-theme.override { color = "red"; })
  volantes-cursors
  wl-clipboard
  kdePackages.polkit-kde-agent-1
  tmux
  mpvpaper
  mpv
  socat
  jq
  satty
  wayfreeze
  ];



  # XDG
  xdg = {
    mime = {
      enable = true;
      defaultApplications = {
        "text/plain" = "org.kde.kate.desktop";
        "application/x-zerosize" = "org.kde.kate.desktop";
        "text/x-nix" = "org.kde.kate.desktop";
        "application/json" = "org.kde.kate.desktop";
        "text/markdown" = "org.kde.kate.desktop";
      };
    };
    portal = {
      enable = true;
      extraPortals = [
        pkgs.xdg-desktop-portal-gtk
        pkgs.kdePackages.xdg-desktop-portal-kde
      ];
    };
  };


  services = {
    # Перифирия
    printing.enable = true;
    libinput.enable = true;
    # Видеосервер: Видеодрайверы и клавиатура
    xserver = {
      enable = true;
      videoDrivers = [ "amdgpu" "nvidia" ];
      xkb = {
        layout = "us, ru";
        options = "grp:alt_shift_toggle";
      };
    };
    # Звук
    pulseaudio.enable = false;
    pipewire = {
      enable = true;
      pulse.enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
    };
    # Автомонтирование внешних устройств
    udisks2.enable = true;
    gvfs.enable = true;
    # Обход блокировок
    cloudflare-warp.enable = true;
    # Пакетные менеджеры и др.
    flatpak.enable = true;
    gnome.gnome-keyring.enable = lib.mkForce false;
    earlyoom.enable = true;
    # GUI
    desktopManager.plasma6.enable = true;
    displayManager = {
      sddm = {
        enable = true;
        wayland.enable = true;
        theme = "dynamic-theme";
        extraPackages = with pkgs; [
          kdePackages.qtmultimedia
        ];
      };
      defaultSession = lib.mkForce "plasma";
    };

  };



  # Пользователи
  users = {
    users = {
      Lohotronya = {
        isNormalUser = true;
        extraGroups = [ "networkmanager" "wheel" "camera" ];
      };
      SF = {
        isNormalUser = true;
        extraGroups = [ "networkmanager" ];
      };
    };
    defaultUserShell = pkgs.zsh;
  };



  # Программы
  programs = {
    nh = {
      enable = true;
      flake = "/home/Lohotronya/nixos-config";
    };
    gphoto2.enable = true;
    kdeconnect.enable = true;
    firefox.enable = true;
    steam = {
      enable = true;
      protontricks.enable = true;
      extest.enable = true;
      extraCompatPackages = with pkgs; [
        proton-ge-bin
      ];
    };
    appimage = {
      enable = true;
      binfmt = true;
      package = pkgs.appimage-run.override {
        extraPkgs = pkgs: [
          pkgs.libepoxy
        ];
      };
    };
    niri = {
      enable = true;
      package = pkgs.niri;
    };
    # Оболочка терминала
    zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestions.enable = true;
      syntaxHighlighting.enable = true;
      shellAliases = {
        ll = "ls -la";
        upd = "nh os switch";
        rbu = "nh os switch && reboot";
        conf = "cd ~/nixos-config && nix run --inputs-from . plasma-manager > plasma.nix && sed -i '/x5bTilingx5d/d' plasma.nix && nh os switch";
        grbg = "nh clean all --keep-since 7d";
        cam = "gio mount gphoto2://Canon_Inc._Canon_Digital_Camera/ && dolphin /run/user/1000/gvfs/ &";
        uncam = "gio mount -u gphoto2://Canon_Inc._Canon_Digital_Camera/";
        push = "cd ~/nixos-config && git add . && git commit -m 'update' && git push";
      };
      ohMyZsh = {
        enable = true;
        plugins = [ "git" "sudo" ];
        theme = "agnoster";
      };
    };
  };



  # Шрифты для терминала
  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.hack
    noto-fonts
    noto-fonts-color-emoji
  ];



  stylix = {
    enable = true;
    enableReleaseChecks = false;
    polarity = "dark";
    opacity.terminal = 0.88;
    base16Scheme = "${pkgs.base16-schemes}/share/themes/black-metal-gorgoroth.yaml";
     override = {
      base00 = "050506"; # основной фон (почти чистый чёрный под обои)
      base01 = "0c0c0e"; # панели и боковые блоки
      base02 = "18181c"; # неактивные рамки и выделения
      base08 = "ff2a2a"; # насыщенный алый акцент (в тон символу на обоях)
      base0D = "ff2a2a";
      base0E = "990000"; # глубокий тёмно-красный для градиента рамки
    };
    cursor = {
      package = pkgs.volantes-cursors;
      name = "volantes_cursors";
      size = 24;
    };
    fonts = {
      monospace = {
        package = pkgs.nerd-fonts.hack;
        name = "Hack Nerd Font";
      };
      sansSerif = {
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono Nerd Font";
      };
      serif = {
        package = pkgs.noto-fonts;
        name = "Noto Serif";
      };
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
    };
  };



  # Безопасность
  security = {
    # Звук
    rtkit.enable = true;
    pam.services = {
      login.kwallet.enable = true;
      sddm.kwallet.enable = true;
      #plasma-login-manager.kwallet.enable = true;
    };
    polkit = {
      enable = true;
      extraConfig = ''
        polkit.addRule(function(action, subject) {
          if (subject.isInGroup("wheel")) {
            return polkit.Result.YES;
          }
        });
      '';
    };
  };



  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.11"; # Did you read the comment?

}

