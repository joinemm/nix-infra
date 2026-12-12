{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.lanCache;
  inherit (config.networking) hostName;
  cachePort = 5000;
  localAddress = "127.0.0.1";
  localCache = "${localAddress}:${toString cachePort}";
  proxyAddress = "127.0.0.1:5001";
  # The local cache can return a miss when every remote peer is offline.
  upstreams = cfg.peers // {
    ${hostName} = cfg.peers.${hostName} // {
      address = localAddress;
    };
  };
in
{
  imports = [
    inputs.niks3.nixosModules.niks3-auto-upload
    inputs.ncro.nixosModules.ncro
  ];

  options.services.lanCache = {
    enable = lib.mkEnableOption "Nix store sharing over Tailscale";

    peers = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            address = lib.mkOption {
              type = lib.types.str;
              description = "The peer's Tailscale IPv4 address.";
            };
            publicKey = lib.mkOption {
              type = lib.types.str;
              description = "The peer's Nix cache signing public key.";
            };
          };
        }
      );
      default = {
        carbon = {
          address = "100.94.138.87";
          publicKey = "carbon-lan-cache-1:5RXePzrOd+MLMTUdNWpiMJL0WIbez68BqBAtMNt5ZrU=";
        };
        cobalt = {
          address = "100.71.79.103";
          publicKey = "cobalt-lan-cache-1:0arBV/5H6DPu1sTRJZGEsdklA9vhKzOWnQD9oZPgR/c=";
        };
        nickel = {
          address = "100.115.135.74";
          publicKey = "nickel-lan-cache-1:uAxZt3n5scJ1aVYtwgcKSKQu/s7cKbF2tweejK5RBBw=";
        };
      };
      description = "LAN cache peers keyed by hostname.";
    };

    metrics = {
      enable = lib.mkEnableOption "the ncro metrics endpoint over Tailscale";
      allowedPeer = lib.mkOption {
        type = lib.types.str;
        description = "Name of the cache peer allowed to scrape the metrics endpoint.";
      };
      port = lib.mkOption {
        type = lib.types.port;
        default = 5002;
        readOnly = true;
        description = "The shared port for remote ncro metrics endpoints.";
      };
    };
  };

  config = lib.mkMerge [
    {
      nix.settings.extra-substituters = [
        "https://cache.joinemm.dev"
      ];

      nix.settings.extra-trusted-public-keys = [
        "cache.joinemm.dev:/xB27CZPB5kZqhM265ExqoHKW3Cltn2R3OZaerATqo4="
      ];

      environment.systemPackages = [
        inputs.niks3.packages.${pkgs.stdenv.hostPlatform.system}.niks3
      ];

      services.niks3-auto-upload = {
        enable = lib.mkDefault false; # enabled on per-host basis
        serverUrl = "https://niks3.joinemm.dev";
        authTokenFile = config.sops.secrets.niks3-api-token.path;
      };
    }
    (lib.mkIf config.services.niks3-auto-upload.enable {
      sops.secrets.niks3-api-token = {
        owner = "root";
        restartUnits = [ "niks3-auto-upload.service" ];
      };
    })
    (lib.mkIf cfg.enable {
      sops.secrets.lan_cache_signing_key.restartUnits = [ "harmonia.service" ];

      services.harmonia.cache = {
        enable = true;
        settings.bind = localCache;
        signKeyPaths = [ config.sops.secrets.lan_cache_signing_key.path ];
      };

      systemd.sockets.harmonia.socketConfig = {
        ListenStream = lib.mkForce [
          localCache
          "${cfg.peers.${hostName}.address}:${toString cachePort}"
        ];
        FreeBind = true;
      };

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ cachePort ];

      services.ncro = {
        enable = true;
        socketActivation = true;
        addUpstreamPublicKeys = false;
        settings = {
          server = {
            listen = proxyAddress;
            cache_priority = 10;
          };
          cache.negative_ttl = "5s";
          logging.timestamps = false;
          upstreams = lib.mapAttrsToList (_: peer: {
            url = "http://${peer.address}:${toString cachePort}";
            priority = 20;
            narinfo_timeout = "500ms";
            public_key = peer.publicKey;
          }) upstreams;
        };
      };

      systemd.services.ncro = {
        wants = [ "harmonia.socket" ];
        after = [ "harmonia.socket" ];
      };

      nix.settings = {
        extra-substituters = [ "http://${proxyAddress}" ];
        extra-trusted-public-keys = lib.mapAttrsToList (_: peer: peer.publicKey) cfg.peers;
        narinfo-cache-negative-ttl = 0;
      };
    })
    (lib.mkIf (cfg.enable && cfg.metrics.enable) {
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ cfg.metrics.port ];

      systemd.services.nginx = {
        requires = [ "tailscale-online.target" ];
        after = [ "tailscale-online.target" ];
        startLimitIntervalSec = lib.mkForce 0;
      };

      services.nginx = {
        enable = true;
        virtualHosts.ncro-metrics = {
          listen = [
            {
              addr = cfg.peers.${hostName}.address;
              inherit (cfg.metrics) port;
            }
          ];
          extraConfig = ''
            allow ${cfg.peers.${cfg.metrics.allowedPeer}.address};
            deny all;
          '';
          locations = {
            "= /metrics".proxyPass = "http://${proxyAddress}";
            "/".return = "404";
          }
          // lib.optionalAttrs config.services.prometheus.exporters.node.enable {
            "= /node-metrics".proxyPass =
              "http://127.0.0.1:${toString config.services.prometheus.exporters.node.port}/metrics";
          };
        };
      };
    })
  ];
}
