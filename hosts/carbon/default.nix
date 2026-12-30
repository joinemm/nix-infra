{
  inputs,
  self,
  config,
  lib,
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
      laptop
      secure-boot
      tpm2
      keyd
      ssh-access
    ])
    inputs.sops-nix.nixosModules.sops
    inputs.disko.nixosModules.disko
    ./disk-config.nix
    ./seclab-nebula.nix
  ];

  system.stateVersion = "25.11";
  nixpkgs.hostPlatform = "x86_64-linux";

  sops = {
    defaultSopsFile = ./secrets.yaml;
    age.keyFile = "/var/lib/sops-nix/key.txt";

    secrets = {
      jira_access_token.owner = config.owner;
      grafana_home_token.owner = config.owner;
      grafana_miso_token.owner = config.owner;
      grafana_vedenemo_token.owner = config.owner;
      wakatime_api_key.owner = config.owner;
    };
  };

  networking.hostName = "carbon";

  services.geoclue2.enableStatic = false;

  services.openssh.openFirewall = false;

  boot = {
    initrd.availableKernelModules = [
      "xhci_pci"
      "thunderbolt"
      "nvme"
      "usb_storage"
      "sd_mod"
    ];

    kernelModules = [ "kvm-intel" ];

    # use experimental Xe driver
    kernelParams = [
      # graphics chip's id: lspci -nn | grep VGA
      "i915.force_probe=!a7a1"
      "xe.force_probe=a7a1"
      # s2idle is best we got, no deep/s3 available
      "mem_sleep_default=s2idle"
    ];
    initrd.kernelModules = [
      "xe"
    ];
  };

  hardware = {
    cpu.intel.updateMicrocode = true;

    graphics = {
      extraPackages = with pkgs; [
        intel-media-driver
        vpl-gpu-rt
        intel-compute-runtime
      ];
    };

    trackpoint = {
      enable = true;
      emulateWheel = true;
    };
  };

  services.fstrim.enable = true;

  services.syncthing.settings.folders = {
    "code".enable = true;
    "codex-sessions".enable = true;
    "notes".enable = true;
    "pictures".enable = true;
    "videos".enable = true;
    "work".enable = true;
    "documents".enable = true;
    "projects".enable = true;
  };

  services.fprintd.enable = true;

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

  systemd.services.syncthing-init.wantedBy = lib.mkForce [ "syncthing.service" ];

  # extra home-manager configuration
  home-manager.users."${config.owner}" = {
    imports = [
      self.homeModules.laptop
    ];

    programs.niri.settings.outputs."eDP-1" = {
      mode = {
        width = 1920;
        height = 1200;
      };
      scale = 1;
    };

    services.way-displays = {
      enable = true;
      # Include unchanged monitors in output updates so Niri preserves their
      # scale and position instead of entering a reconfiguration loop.
      package = pkgs.way-displays.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./way-displays-complete-config.patch ];
        nativeCheckInputs = (old.nativeCheckInputs or [ ]) ++ [ pkgs.cmocka ];
        doCheck = true;
        checkPhase = ''
          runHook preCheck
          make test-act
          runHook postCheck
        '';
      });
      settings = {
        ARRANGE = "COLUMN";
        ALIGN = "MIDDLE";
        ORDER = [
          "!.*$"
          "eDP-1"
        ];
        SCALING = false;
        AUTO_SCALE = false;
        VRR_OFF = [ "!.*$" ];
        CALLBACK_CMD = "true";
      };
    };

    programs.foot.fontSize = 12;

    # home.file =
    #   let
    #     stignore = ''
    #       #include .stglobalignore
    #     '';
    #   in
    #   {
    #     "code/.stignore".text = stignore;
    #     "notes/.stignore".text = stignore;
    #     "pictures/.stignore".text = stignore;
    #     "videos/.stignore".text = stignore;
    #     "work/.stignore".text = stignore;
    #     "documents/.stignore".text = stignore;
    #     "projects/.stignore".text = stignore;
    #   };
  };
}
