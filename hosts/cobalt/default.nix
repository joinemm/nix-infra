{
  inputs,
  lib,
  self,
  config,
  pkgs,
  ...
}:
{
  imports = lib.flatten [
    (with self.profiles; [
      core
      workstation
    ])
    (with self.nixosModules; [
      zfs
      secure-boot
      cache
      ssh-access
      keyd
    ])
    (with inputs.nixos-hardware.nixosModules; [
      common-cpu-amd
      common-cpu-amd-pstate
      common-pc-ssd
      common-pc
      gigabyte-b550 # fixes suspend
    ])
    inputs.sops-nix.nixosModules.sops
    ./hardware-configuration.nix
    ./9070XT.nix
  ];

  system.stateVersion = "23.11";

  sops = {
    defaultSopsFile = ./secrets.yaml;
    age = {
      keyFile = "/var/lib/sops-nix/key.txt";
      sshKeyPaths = lib.mkForce [ ];
    };

    secrets = {
      jira_access_token.owner = config.owner;
      grafana_home_token.owner = config.owner;
      grafana_miso_token.owner = config.owner;
      grafana_vedenemo_token.owner = config.owner;
      wakatime_api_key.owner = config.owner;
    };
  };

  networking = {
    hostName = "cobalt";
    hostId = "c5a9072d";
  };

  # allow launcher.keychron.com to access my M5 mouse
  services.udev.extraRules = ''
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="3434", ATTRS{idProduct}=="d028", MODE="0660", GROUP="users", TAG+="uaccess", TAG+="udev-acl"

    # Set the Logitech C920 zoom when it connects.
    ACTION=="add", SUBSYSTEM=="video4linux", KERNEL=="video[0-9]*", ATTR{index}=="0", ATTRS{idVendor}=="046d", ATTRS{idProduct}=="082d", RUN+="${pkgs.v4l-utils}/bin/v4l2-ctl --device=$devnode --set-ctrl=zoom_absolute=120"
  '';

  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;

  # Sample rates for Topping D10 USB DAC
  services.pipewire.extraConfig = {
    pipewire."99-topping-D10" = {
      "context.properties"."default.clock.allowed-rates" = [
        44100
        48000
        88200
        96000
        176400
        192000
        352800
        384000
      ];
    };
  };

  # disable TPM2 to boot faster
  boot.initrd.systemd.tpm2.enable = false;

  boot.initrd.availableKernelModules = lib.mkForce [
    "autofs4"
    "nvme"
    "xhci_hcd"
    "xhci_pci"
    "usbhid"
    "hid_generic"
  ];
  boot.blacklistedKernelModules = [ "ahci" ];

  # don’t shutdown when power button is short-pressed
  services.logind.settings.Login.HandlePowerKey = "ignore";

  services.syncthing.settings.folders = {
    "code".enable = true;
    "codex-sessions".enable = true;
    "documents".enable = true;
    "notes".enable = true;
    "pictures".enable = true;
    "videos".enable = true;
    "work".enable = true;
    "projects".enable = true;
  };

  services.niks3-auto-upload.enable = true;
  services.tailscale.prometheusMetrics.enable = true;

  services.prometheus.exporters.node = {
    enable = true;
    listenAddress = "127.0.0.1";
  };

  services.lanCache = {
    enable = true;
    metrics = {
      enable = true;
      allowedPeer = "nickel";
    };
  };

  # extra home-manager configuration
  home-manager.users."${config.owner}" = {
    programs.niri.settings.outputs."DP-1" = {
      mode = {
        width = 3440;
        height = 1440;
        refresh = 144.001;
      };
      scale = 1;
      position = {
        x = 0;
        y = 0;
      };
    };
  };
}
