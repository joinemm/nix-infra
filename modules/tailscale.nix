{
  config,
  lib,
  pkgs,
  ...
}:
let
  metricsDirectory = "/run/tailscale-metrics";
in
{
  options.services.tailscale.prometheusMetrics.enable =
    lib.mkEnableOption "Tailscale metrics through node exporter";

  config = lib.mkMerge [
    {
      services.tailscale = {
        enable = true;
        useRoutingFeatures = lib.mkDefault "client";
        disableUpstreamLogging = true;
      };

      # Use key-based OpenSSH over Tailscale without exposing port 22 on
      # physical network interfaces. localhost remains accessible.
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];
    }
    (lib.mkIf config.services.tailscale.prometheusMetrics.enable {
      services.prometheus.exporters.node.extraFlags = [
        "--collector.textfile.directory=${metricsDirectory}"
      ];
      systemd.tmpfiles.rules = [ "d ${metricsDirectory} 0755 root root -" ];

      systemd.services.tailscale-metrics = {
        after = [ "tailscaled.service" ];
        path = [ pkgs.coreutils ];
        serviceConfig.Type = "oneshot";
        script = ''
          tmp=$(mktemp ${metricsDirectory}/.tailscale.XXXXXX)
          trap 'rm -f -- "$tmp"' EXIT
          ${lib.getExe config.services.tailscale.package} debug metrics > "$tmp"
          chmod 0644 "$tmp"
          mv -f -- "$tmp" ${metricsDirectory}/tailscale.prom
        '';
      };
      systemd.timers.tailscale-metrics = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "15s";
          OnUnitActiveSec = "15s";
          AccuracySec = "1s";
        };
      };
    })
  ];
}
