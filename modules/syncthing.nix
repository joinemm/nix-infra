{
  config,
  lib,
  ...
}:
{
  services.nginx.virtualHosts.ncro-metrics.locations."= /syncthing-metrics" =
    lib.mkIf (config.services.lanCache.metrics.enable or false)
      {
        proxyPass = "http://${config.services.syncthing.guiAddress}/metrics";
      };

  services.syncthing = {
    enable = true;

    group = "users";
    user = lib.mkDefault config.owner;
    dataDir = lib.mkDefault "/home/${config.owner}";

    openDefaultPorts = lib.mkDefault true;
    overrideDevices = true;
    overrideFolders = true;

    settings = {
      # don't submit anonymous usage data
      options.urAccepted = -1;

      gui.user = "admin";
      gui.metricsWithoutAuth = lib.mkIf (config.services.lanCache.metrics.enable or false) true;

      devices = {
        "nickel" = {
          id = "2Q3IHVZ-44UTRFW-2OOLU2P-J6L4ZAZ-PYAW7YR-T77JOZP-XOC4FG6-GSRAMAK";
          # Discover local peers normally, with an explicit Tailscale address.
          addresses = [
            "dynamic"
            "tcp://100.115.135.74:22000"
          ];
        };
        "cobalt" = {
          id = "75G5FQ2-4573B6V-CIAQYBB-AFBHADB-CAQVWCW-K3FMRP4-DAENIRD-B35BEQA";
        };
        "carbon" = {
          id = "JEVLI3N-H6CCYER-7O7HQVO-IH34TVJ-ORC6ONB-QPF6T2O-5PYFOJK-B3UQPAF";
        };
        "pixel" = {
          id = "7YCKNIE-345NVSB-PV7XBDE-SBACGZA-LTZGLXT-R44IRUF-4RFSJ7P-NRJZXQL";
          addresses = [
            "dynamic"
            "tcp://100.87.156.1:22000"
          ];
        };
      };

      folders =
        let
          dir = config.services.syncthing.dataDir;
        in
        {
          "code" = {
            enable = lib.mkDefault false;
            id = "asqhs-gxzl4";
            path = "${dir}/code";
            devices = [
              "nickel"
              "cobalt"
              "carbon"
            ];
            ignorePerms = false;
          };
          "codex-sessions" = {
            enable = lib.mkDefault false;
            id = "codex-sessions";
            path = "${dir}/.codex/sessions";
            devices = [
              "nickel"
              "cobalt"
              "carbon"
            ];
            ignorePerms = false;
          };
          "projects" = {
            enable = lib.mkDefault false;
            id = "z6hjs-fj7jy";
            path = "${dir}/projects";
            devices = [
              "nickel"
              "cobalt"
              "carbon"
            ];
          };
          "documents" = {
            enable = lib.mkDefault false;
            id = "rg3sy-y9wvv";
            path = "${dir}/documents";
            devices = [
              "nickel"
              "cobalt"
              "carbon"
              "pixel"
            ];
          };
          "notes" = {
            enable = lib.mkDefault false;
            id = "jmdvx-nzh9p";
            path = "${dir}/notes";
            devices = [
              "nickel"
              "cobalt"
              "carbon"
              "pixel"
            ];
          };
          "pictures" = {
            enable = lib.mkDefault false;
            id = "zuaps-ign9t";
            path = "${dir}/pictures";
            devices = [
              "nickel"
              "cobalt"
              "carbon"
            ];
          };
          "videos" = {
            enable = lib.mkDefault false;
            id = "hmrxy-xkgrb";
            path = "${dir}/videos";
            devices = [
              "nickel"
              "cobalt"
              "carbon"
            ];
          };
          "work" = {
            enable = lib.mkDefault false;
            id = "meugk-eipcy";
            path = "${dir}/work";
            devices = [
              "nickel"
              "cobalt"
              "carbon"
            ];
            ignorePerms = false;
          };
        };
    };
  };
}
