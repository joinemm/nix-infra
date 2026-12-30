{
  self,
  config,
  lib,
  mkBackup,
  ...
}:
{
  imports = [ self.nixosModules.syncthing ];

  sops.secrets = {
    syncthing_password = {
      owner = config.services.syncthing.user;
      restartUnits = [ "syncthing-init.service" ];
    };
    syncthing_cert.owner = "root";
    syncthing_key.owner = "root";
  };

  services.syncthing = {
    # Keep both the synced files and the database on the NVMe root filesystem.
    dataDir = "/var/lib/syncthing";
    settings.gui.insecureSkipHostcheck = true;

    guiPasswordFile = config.sops.secrets.syncthing_password.path;
    key = config.sops.secrets.syncthing_key.path;
    cert = config.sops.secrets.syncthing_cert.path;

    settings.folders = {
      "code".enable = true;
      "codex-sessions".enable = true;
      "documents".enable = true;
      "notes".enable = true;
      "pictures".enable = true;
      "videos".enable = true;
      "work".enable = true;
      "projects".enable = true;
    };
  };

  services.restic.backups.syncthing = mkBackup "syncthing" {
    paths = lib.mapAttrsToList (_: folder: folder.path) config.services.syncthing.settings.folders;
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/syncthing 0755 ${config.owner} users"
    "d ${config.services.syncthing.dataDir}/.codex 0700 ${config.services.syncthing.user} users"
  ];

  services.nginx.virtualHosts."sync.lab.joinemm.dev" = {
    serverAliases = [ "syncthing.lab.joinemm.dev" ];
    useACMEHost = "lab.joinemm.dev";
    forceSSL = true;
    locations."/".proxyPass = "http://${config.services.syncthing.guiAddress}";
  };
}
