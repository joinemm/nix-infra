{ inputs, lib, ... }:
let
  ghaf-infra-hosts =
    let
      machines = import "${inputs.ghaf-infra}/hosts/machines.nix";
      User = "jrautiola";
    in
    {
      "*.cloudapp.azure.com" = {
        inherit User;
      };
    }
    # map over machine definitions in ghaf-infra and add all of them
    // lib.mapAttrs' (
      name: attrs:
      lib.nameValuePair "${name} ${attrs.machine.ip}" {
        HostName = attrs.machine.ip;
        inherit User;
      }
    ) (lib.filterAttrs (_: host: host ? machine) machines);
in
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        ForwardAgent = false;
        IdentitiesOnly = true;
        PubkeyAcceptedAlgorithms = [ "ssh-mldsa44-ed25519" ];
      };

      # no ML-DSA support
      "github.com".PubkeyAcceptedAlgorithms = [
        "ssh-mldsa44-ed25519"
        "ssh-ed25519"
      ];

      misobot.HostName = "5.161.235.21";
      nickel.HostName = "192.168.1.20";
      carbon.HostName = "100.94.138.87";
      cobalt.HostName = "100.71.79.103";

      oxygen = {
        HostName = "65.21.249.145";
        # IdentityFile = "~/.ssh/p384.pub";
        # CertificateFile = "~/.ssh/p384-cert.pub";
      };

      kodi = {
        HostName = "192.168.1.220";
        User = "root";
      };

      oracle = {
        HostName = "129.151.193.22";
        User = "ubuntu";
      };

      "lab.joinemm.dev *.lab.joinemm.dev" = {
        ConnectTimeout = 3;
      };
    }
    // ghaf-infra-hosts;
  };
}
