{
  pkgs,
  config,
  ...
}:
{
  imports = [
    ./mullvad.nix
    ./airvpn.nix
  ];
  sops.secrets = {
    vpn-secrets.owner = "root";
  };

  # OpenConnect needs a NetworkManager secret agent to obtain a fresh login cookie.
  programs.nm-applet.enable = true;

  networking.hosts = {
    "10.151.12.79" = [ "confluence.tii.ae" ];
  };

  networking.networkmanager = {
    plugins = with pkgs; [
      networkmanager-openconnect
      networkmanager-openvpn
    ];
    ensureProfiles = {
      environmentFiles = [
        config.sops.secrets.vpn-secrets.path
      ];

      profiles = {
        OfficeVPN = {
          connection = {
            id = "Office";
            type = "vpn";
            autoconnect = false;
          };

          vpn = {
            service-type = "org.freedesktop.NetworkManager.openconnect";
            gateway = "109.204.204.138:10443";
            protocol = "fortinet";
            cookie-flags = "2";
            gateway-flags = "2";
            gwcert-flags = "2";
          };

          vpn-secrets = {
            save_passwords = "yes";
            "form:_login:username" = "joonas.rautiola@ssrc.fi";
            # SHA-256 public key pin for the office VPN gateway.
            "certificate:109.204.204.138:10443" =
              "pin-sha256:hmV5FVHetgusPXnKRXlri9BUSGqmJ+4Sjk8NdZubSuA=";
          };

          ipv4 = {
            method = "auto";
            never-default = true;
            ignore-auto-dns = true;
            dns = "172.18.16.137";
          };

          ipv6.method = "disabled";
        };

        TIIVPN = {
          connection = {
            id = "TIIVPN";
            type = "vpn";
            autoconnect = false;
          };

          vpn = {
            service-type = "org.freedesktop.NetworkManager.openconnect";
            gateway = "access.tii.ae";
            protocol = "gp";
            cookie-flags = "2";
            gateway-flags = "2";
            gwcert-flags = "2";
          };

          vpn-secrets = {
            "form:_login:user" = "joonas.rautiola";
            save_passwords = "yes";
          };

          ipv4 = {
            method = "auto";
            never-default = true;
          };

          ipv6.method = "disabled";
        };
      };
    };
  };
}
