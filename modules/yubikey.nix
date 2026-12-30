{
  pkgs,
  lib,
  config,
  ...
}:
{
  services = {
    pcscd.enable = true;
    udev.packages = [ pkgs.yubikey-personalization ];
  };

  security.pam = {
    u2f = {
      enable = true;
      settings = {
        cue = true;
        cue_prompt = " Touch the Yubikey to continue...";
        interactive = false;
        origin = "pam://yubi";

        # generated with pamu2fcfg -n -o pam://yubi
        authfile = pkgs.writeText "u2f-mappings" (
          lib.concatStrings [
            config.owner
            ":oM+DMf4lQT2nIg1oXQEt7lenFcX2FK00qI0yy2UPdG1mIXgRuoCve+ah4sY0VeVbBm+O40ULv84r6C5XgcE7Ww==,lqYsszFYfRWN/afLKa2LLOvYSt/cwLLbau08M1w4l8kluyC5jPBjrswub+U6cHyU1mi0s8KJdSKZNQQYCpquZw==,es256,+presence" # keychain
            ":nxUeYfbMHp0/1IsZXzDTj5uU/fDkbDLUPjGTQXYz60QpPCbI8St5jsTSTNfCBaNys6BMICQO1AWkF41OE6RVQg==,gUIRzPMKE05QCk/tUvlr0d6fpfQum5uhCYmpx0+zc/Qf+AH4nllDwG1P7R4GN07KhFjm2Fn3+sko4Pkcrh7TJA==,es256,+presence" # backup
          ]
        );
      };
    };

    services = {
      sudo.u2f.enable = true;
      login.u2f.enable = false;
    };
  };

  services.yubikey-agent = {
    enable = true;
    # remove after https://github.com/NixOS/nixpkgs/pull/605248 is in unstable
    package = pkgs.yubikey-agent.overrideAttrs (finalAttrs: {
      version = "0.2.0";
      src = pkgs.fetchFromGitHub {
        owner = "FiloSottile";
        repo = "yubikey-agent";
        tag = "v${finalAttrs.version}";
        hash = "sha256-YIIw2pqEoG1jZs9uQfhaXM5Tfj6aXTIrpQ4UrAbY/nY=";
      };
      vendorHash = "sha256-yPzy0r5ogxSE6A433OalqcGVuEvtLm+Vn2fRSXfWdk4=";
    });
  };

  environment.systemPackages = with pkgs; [
    yubikey-manager # provides ykman
    cryptsetup
    age-plugin-yubikey
  ];
}
