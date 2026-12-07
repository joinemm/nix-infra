{
  lib,
  pkgs,
  self,
  ...
}:
let
  inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) libre-closet;
  domain = "closet.lab.joinemm.dev";
  port = "3220";
in
{
  systemd.services.libre-closet = {
    description = "Libre Closet";
    wantedBy = [ "multi-user.target" ];

    environment = {
      HOST = "127.0.0.1";
      PORT = port;
      DATA_PATH = "/var/lib/libre-closet";
      SITE_URL = "https://${domain}";
    };

    serviceConfig = {
      ExecStart = lib.getExe libre-closet;
      DynamicUser = true;
      StateDirectory = "libre-closet";
      StateDirectoryMode = "0700";
      Restart = "on-failure";
    };
  };

  services.nginx.virtualHosts.${domain} = {
    useACMEHost = "lab.joinemm.dev";
    forceSSL = true;
    locations."/".proxyPass = "http://127.0.0.1:${port}";
  };
}
