{
  pkgs,
  ...
}:
{
  networking.hostName = "oursbook3";

  system.stateVersion = "26.05";

  # Activate Flakes
  nix.package = pkgs.nixVersions.stable;
  nix.extraOptions = ''
    experimental-features = nix-command flakes ca-derivations
  '';
  # Add an Acces point for WiFi sharing because gnome Hotspot does not work
  #services.create_ap = {
  #  enable = true;
  #  settings = {
  #    INTERNET_IFACE = "enp44s0u1u4";
  #    WIFI_IFACE = "wlp0s20f3";
  #    SSID = "OursbookAP";
  #    PASSPHRASE = "nounours666";
  #  };
  #};

  imports = [
    ./oursbook3-hardware-configuration.nix
    ../modules/common.nix
    ../modules/development.nix
    ../modules/graphical.nix
  ];

  environments.mickours.common = {
    enable = true;
    keyFiles = [ ];
  };

  environments.mickours.graphical.enable = true;
  environments.mickours.graphical.myuser = "mmercier";
  environments.mickours.development.enable = true;

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use swap only if needed
  boot.kernel.sysctl = {
    "vm.swappiness" = 10;
  };

  # Use a pinned kernel
  # boot.kernelPackages = pkgs.linuxPackages_6_1;

  # Use a specific kernel that does not fail with nouveau
  # WARNING: not working, still some issue after suspend (wayland restarts)
  #boot.kernelPackages = pkgs.linuxPackagesFor (pkgs.linux_5_10.override {
  #  argsOverride = rec {
  #    version = "5.10.94";
  #    src = pkgs.fetchurl {
  #          url = "mirror://kernel/linux/kernel/v5.x/linux-${version}.tar.xz";
  #          sha256 = "sha256-KP9Eqkqaih6lKudORI2mF0yk/wQt3CAuNrFXyVHNdQg=";
  #    };
  #    modDirVersion = version;
  #    };
  #});

  # Enable firmware updates
  services.fwupd.enable = true;

  programs.evolution.enable = true;

  # Add virtualbox and docker
  virtualisation = {
    # virtualbox.host.enable = true;
    # libvirtd.enable = true;
    docker.enable = true;
    docker.package = pkgs.docker_29;
    podman.enable = true;
  };

  # Enable cross compilation
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  # programs.singularity.enable = true;

  # Add docker and libvirt users
  users.extraUsers.mmercier.extraGroups = [
    "docker"
    # "libvirtd"
    "kvm"
  ];

  # Enable Nvidia proprietary driver
  # WARNING: Requires to activate "Discrete" GPU on the BIOS display setting.
  # Also, Nvidia driver is buggy and does not work properly after suspend.
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia.nvidiaSettings = true;
  hardware.nvidia.powerManagement.enable = true;
  hardware.nvidia.powerManagement.finegrained = false;
  hardware.nvidia.modesetting.enable = true;
  # hardware.nvidia.package = config.boot.kernelPackages.nvidiaPackages.stable;
  # # Add docker support
  hardware.nvidia.open = true;
  hardware.nvidia-container-toolkit.enable = true;

  # enable nitrokey
  hardware.nitrokey.enable = true;
  services.pcscd.enable = true;
  programs.gnupg.agent.enable = true;
  programs.gnupg.agent.enableSSHSupport = true;
  # Additional packages
  # nitrokey-app2
  # pynitrokey

  environment.systemPackages = with pkgs; [
    android-tools
    lm_sensors
    jetbrains.webstorm
    # vscode-fhs # build fails with nixpkgs ac588ef (2026-11-08)
    go
    nh
    helix
    android-studio
    pass
    nitrokey-app2
    pynitrokey
    # fido2-token, to set/query the FIDO2 PIN of the key
    libfido2
    btop-rocm

    krita
    geary
    slack
  ];

  services.ollama = {
    enable = true;
    package = pkgs.ollama-cuda;
    # loadModels = [ "llama3.2:3b" "deepseek-r1:1.5b"];
  };

  systemd.services.vps-backups = rec {
    description = "Backup my VPS (${startAt})";
    startAt = "daily";
    path = [
      pkgs.openssh
      pkgs.rsync
    ];

    serviceConfig = {
      User = "mmercier";
      Group = "users";
      ExecStart = ''${pkgs.rsync}/bin/rsync --rsync-path=/run/current-system/sw/bin/rsync -e"ssh -v -o StrictHostKeyChecking=no" -avz root@vps:/data /home/mmercier/Backups/VPS'';
    };
  };

  services.fprintd.enable = true;

  services.usbguard = {
    enable = true;
    # To allow all currently connected devices, regenerate the rules with:
    #   usbguard generate-policy | sed 's/[[:space:]]*$//' > deployments/oursbook3-usbguard-rules.conf
    # Rules are NixOS-managed, so they can't be changed through the usbguard IPC.
    rules = builtins.readFile ./oursbook3-usbguard-rules.conf;
  };

  # Add personal account
  #users.users.mickours.isSystemUser = true;
  users.extraUsers.mickours = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "lp"
      "networkmanager"
      "pipewire"
      "docker"
    ];
    shell = pkgs.zsh;
  };
}
