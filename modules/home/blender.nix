{
  config,
  lib,
  pkgs,
  ...
}:

let
  blenderMcpVersion = "2.5.3";
  blenderMcpWheel = pkgs.fetchurl {
    url = "https://files.pythonhosted.org/packages/4f/65/b840258b3e111b647daf6adfbef38c1f222d4b3765168eb27f44bc9a0443/mcp_for_blender-${blenderMcpVersion}-py3-none-any.whl";
    hash = "sha256-m3i+H7ymAiOBV3BRtZBOVWLVVboxjh50eRSv5Uw1xR8=";
  };
  blenderScripts = "blender/${lib.versions.majorMinor pkgs.blender.version}/scripts";
in
{
  home.packages = with pkgs; [
    blender
    openscad
  ];

  xdg.configFile."${blenderScripts}/addons/blender_mcp.py".source =
    pkgs.runCommand "blender-mcp-${blenderMcpVersion}.py" { nativeBuildInputs = [ pkgs.unzip ]; }
      ''
        unzip -p ${blenderMcpWheel} blender_mcp/bundled/addon.py > "$out"
      '';

  xdg.configFile."${blenderScripts}/startup/enable_blender_mcp.py".text = ''
    import addon_utils
    import bpy

    def enable_addon():
        if not addon_utils.check("blender_mcp")[1]:
            addon_utils.enable("blender_mcp", default_set=True)

    def register():
        # Blender initializes add-on paths after loading startup scripts.
        bpy.app.timers.register(enable_addon)
  '';

  programs.mcp.servers = {
    blender = {
      command = lib.getExe' pkgs.uv "uvx";
      args = [
        "--python"
        (lib.getExe pkgs.python313)
        "mcp-for-blender==${blenderMcpVersion}"
      ];
      env = {
        BLENDERMCP_ADDONS_DIR = "${config.xdg.configHome}/${blenderScripts}/addons";
        BLENDER_HOST = "127.0.0.1";
        DISABLE_TELEMETRY = "true";
      };
      startup_timeout_sec = 120;
    };

    openscad = {
      command = lib.getExe' pkgs.uv "uvx";
      args = [
        "--python"
        (lib.getExe pkgs.python313)
        "openscad-mcp==0.6.1"
      ];
      env.OPENSCAD_PATH = lib.getExe pkgs.openscad;
      env_vars = [
        "DISPLAY"
        "XAUTHORITY"
        "WAYLAND_DISPLAY"
        "XDG_RUNTIME_DIR"
      ];
      startup_timeout_sec = 120;
    };
  };
}
