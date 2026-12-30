{
  config,
  inputs,
  lib,
  pkgs,
  self,
  ...
}:
let
  prometheusUid = "P1809F7CD0C75ACF3";
  discordContactPoint = "Discord";
  nebulaTargets = {
    nickel = config.services.nebula.networks.milkyway.settings.stats.listen;
    oxygen =
      self.nixosConfigurations.oxygen.config.services.nebula.networks.milkyway.settings.stats.listen;
  };
  syncthingDashboard = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/adinhodovic/syncthing-mixin/8f4e087a00c3214335719c65739100ccbdec48f2/dashboards_out/syncthing-overview.json";
    hash = "sha256-Z9kozsX5PDF5CyNFpyp0q/sRpzcdKXwsBlFd2GnJB0k=";
  };
  tailscaleDashboard = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/Zydepoint/Tailscale-dashboard/4e3b8347960828ecd3ad9cddcb3e9153255624d8/dashboard-json.txt";
    hash = "sha256-0pxYQBf+nlb+ROj88xaXivOcZ4sCb919UqgykFgLOdo=";
  };
  workstationTargets =
    port: labels:
    map
      (peer: {
        targets = [ "${config.services.lanCache.peers.${peer}.address}:${toString port}" ];
        labels = labels // {
          instance = peer;
        };
      })
      [
        "carbon"
        "cobalt"
      ];
in
{
  sops.secrets.grafana_oidc_client_secret = {
    owner = "grafana";
    restartUnits = [ "grafana.service" ];
  };

  sops.secrets.discord_webhook_url = { };
  sops.templates."grafana-discord.env" = {
    content = "DISCORD_WEBHOOK_URL=${config.sops.placeholder.discord_webhook_url}";
    restartUnits = [ "grafana.service" ];
  };
  systemd.services.grafana.serviceConfig.EnvironmentFile =
    config.sops.templates."grafana-discord.env".path;

  services.prometheus = {
    enable = true;
    port = 9090;
    listenAddress = "0.0.0.0";
    checkConfig = true;
    globalConfig.scrape_interval = "15s";

    scrapeConfigs = [
      {
        job_name = "nebula";
        static_configs = lib.mapAttrsToList (host: target: {
          targets = [ target ];
          labels.instance = host;
        }) nebulaTargets;
      }
      {
        job_name = "node_exporter";
        static_configs = [
          {
            targets = [
              "127.0.0.1:${toString config.services.prometheus.exporters.node.port}"
            ];
          }
        ]
        ++ workstationTargets config.services.lanCache.metrics.port { __metrics_path__ = "/node-metrics"; };
      }
      {
        job_name = "immich";
        static_configs = [
          {
            targets = [
              "127.0.0.1:8081"
            ];
          }
        ];
      }
      {
        job_name = "nixarr";
        static_configs = [
          {
            targets = [
              "127.0.0.1:${toString config.nixarr.radarr.exporter.port}"
              "127.0.0.1:${toString config.nixarr.sonarr.exporter.port}"
              "127.0.0.1:${toString config.nixarr.prowlarr.exporter.port}"
              "127.0.0.1:${toString config.nixarr.wireguard.exporter.port}"
            ];
          }
        ];
      }
      {
        job_name = "ncro";
        static_configs = [
          {
            targets = [ config.services.ncro.settings.server.listen ];
            labels.instance = "nickel";
          }
        ]
        ++ workstationTargets config.services.lanCache.metrics.port { };
      }
      {
        job_name = "harmonia";
        static_configs = [
          {
            targets = [ config.services.harmonia.cache.settings.bind ];
            labels.instance = "nickel";
          }
        ]
        ++ workstationTargets 5000 { };
      }
      {
        job_name = "syncthing";
        metrics_path = "/syncthing-metrics";
        static_configs = workstationTargets config.services.lanCache.metrics.port {
          cluster = "workstations";
        };
      }
      {
        job_name = "lact";
        metrics_path = "/lact-metrics";
        static_configs = [
          {
            targets = [
              "${config.services.lanCache.peers.cobalt.address}:${toString config.services.lanCache.metrics.port}"
            ];
            labels.instance = "cobalt";
          }
        ];
      }
    ];
  };

  services.grafana = {
    enable = true;
    settings = {
      server = {
        domain = "grafana.lab.joinemm.dev";
        http_port = 3000;
        http_addr = "0.0.0.0";
        root_url = "https://grafana.lab.joinemm.dev/";
      };

      # allow html for blocky panel with buttons
      panels.disable_sanitize_html = true;

      # disable telemetry
      analytics = {
        reporting_enabled = false;
        feedback_links_enabled = false;
      };

      auth.disable_login_form = true;
      "auth.basic".enabled = false;

      "auth.generic_oauth" = {
        enabled = true;
        name = "Authelia";
        client_id = "grafana";
        client_secret = "$__file{${config.sops.secrets.grafana_oidc_client_secret.path}}";
        scopes = "openid profile email groups";
        auth_url = "https://auth.lab.joinemm.dev/api/oidc/authorization";
        token_url = "https://auth.lab.joinemm.dev/api/oidc/token";
        api_url = "https://auth.lab.joinemm.dev/api/oidc/userinfo";
        use_pkce = true;
        auth_style = "InHeader";
        login_attribute_path = "preferred_username";
        groups_attribute_path = "groups";
        name_attribute_path = "name";
        allow_assign_grafana_admin = true;
        role_attribute_path = "contains(groups[*], 'admin') && 'GrafanaAdmin' || 'Viewer'";
      };

      security.secret_key = "6e181acc464d46c15a3e4f905fd566c876bb9d32d7e6055289251b184c356bf5";
    };

    provision.datasources.settings.datasources = [
      {
        isDefault = true;
        name = "prometheus";
        uid = prometheusUid;
        type = "prometheus";
        url = "http://${config.services.prometheus.listenAddress}:${toString config.services.prometheus.port}";
      }
    ];

    provision.alerting.contactPoints.settings.contactPoints = [
      {
        name = discordContactPoint;
        receivers = [
          {
            uid = "nebula-discord";
            type = "discord";
            settings.url = "$DISCORD_WEBHOOK_URL";
          }
        ];
      }
    ];

    provision.alerting.rules.settings.groups = [
      {
        name = "Nebula";
        folder = "Alerts";
        interval = "60s";
        rules = lib.mapAttrsToList (host: _: {
          uid = "nebula-cert-expiry-${host}";
          title = "Nebula certificate expiry (${host})";
          condition = "C";
          for = "1m";
          noDataState = "NoData";
          execErrState = "Error";
          notification_settings.receiver = discordContactPoint;
          annotations.summary = "${host} Nebula certificate expires in {{ humanizeDuration $values.A.Value }}";
          data = [
            {
              refId = "A";
              datasourceUid = prometheusUid;
              relativeTimeRange = {
                from = 600;
                to = 0;
              };
              model = {
                refId = "A";
                expr = ''nebula_certificate_ttl_seconds{job="nebula",instance="${host}"}'';
                instant = true;
                range = false;
              };
            }
            {
              refId = "C";
              datasourceUid = "__expr__";
              relativeTimeRange = {
                from = 0;
                to = 0;
              };
              model = {
                refId = "C";
                type = "threshold";
                expression = "A";
                datasource = {
                  type = "__expr__";
                  uid = "__expr__";
                };
                conditions = [
                  {
                    type = "query";
                    evaluator = {
                      type = "lt";
                      params = [ 604800 ]; # 7 days
                    };
                    operator.type = "and";
                    query.params = [ "C" ];
                    reducer.type = "last";
                  }
                ];
              };
            }
          ];
        }) nebulaTargets;
      }
    ];

    provision.dashboards.settings.providers = [
      {
        name = "ncro";
        type = "file";
        options.path = pkgs.linkFarm "ncro-dashboard" {
          "ncro.json" = "${inputs.ncro}/contrib/grafana-dashboard.json";
        };
      }
      {
        name = "workstations";
        type = "file";
        options.path = pkgs.runCommand "workstation-dashboards" { nativeBuildInputs = [ pkgs.jq ]; } ''
          mkdir -p "$out"
          cp ${syncthingDashboard} "$out/syncthing.json"
          jq --arg datasource ${prometheusUid} '
            del(.id)
            | walk(if type == "object" and .type? == "prometheus" and has("uid")
                then .uid = $datasource else . end)
            | (.templating.list[] | select(.name == "job") | .current) = { text: "node_exporter", value: "node_exporter" }
          ' ${tailscaleDashboard} > "$out/tailscale.json"
        '';
      }
    ];
  };

  services.nginx.virtualHosts."grafana.lab.joinemm.dev" = {
    useACMEHost = "lab.joinemm.dev";
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString config.services.grafana.settings.server.http_port}";
    };
    locations."/api/live/" = {
      proxyPass = "http://127.0.0.1:${toString config.services.grafana.settings.server.http_port}";
      proxyWebsockets = true;
    };
  };

  services.nginx.virtualHosts."prometheus.lab.joinemm.dev" = {
    useACMEHost = "lab.joinemm.dev";
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString config.services.prometheus.port}";
    };
  };
}
