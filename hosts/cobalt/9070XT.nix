{ pkgs, ... }:
{
  # Most software has the HIP libraries hard-coded. Workaround with tmpfiles
  systemd.tmpfiles.rules =
    let
      rocmEnv = pkgs.symlinkJoin {
        name = "rocm-combined";
        paths = with pkgs.rocmPackages; [
          rocblas
          hipblas
          clr
        ];
      };
    in
    [
      "L+ /opt/rocm - - - - ${rocmEnv}"
    ];

  nixpkgs.config.rocmSupport = true;

  boot.kernelModules = [ "kvm-amd" ];

  hardware.amdgpu = {
    initrd.enable = false;
    opencl.enable = true;
    zluda.enable = true;
    overdrive.enable = true;
  };

  environment.systemPackages = with pkgs; [
    clinfo
  ];

  services.lact = {
    enable = true;
    settings = {
      version = 7;
      daemon = {
        log_level = "info";
        admin_group = "wheel";
        metrics.collector_address = "http://127.0.0.1:4318/v1/metrics";
      };
    };
  };

  services.opentelemetry-collector = {
    enable = true;
    package = pkgs.opentelemetry-collector-contrib;
    settings = {
      receivers.otlp.protocols.http.endpoint = "127.0.0.1:4318";
      exporters.prometheus.endpoint = "127.0.0.1:9464";
      service.pipelines.metrics = {
        receivers = [ "otlp" ];
        exporters = [ "prometheus" ];
      };
    };
  };

  services.nginx.virtualHosts.ncro-metrics.locations."= /lact-metrics".proxyPass =
    "http://127.0.0.1:9464/metrics";
}
