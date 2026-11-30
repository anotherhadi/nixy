# spilltea CA
{
  flake.modules.nixos.cybersecurity = {
    config,
    lib,
    ...
  }: let
    cert = ./spilltea-ca.pem;
  in
    lib.mkIf (builtins.elem "spilltea-ca" config.nixy.secrets.available) {
      sops.secrets."spilltea/mitmproxy-ca.pem" = {
        key = "spilltea-ca";
        owner = config.nixy.username;
        mode = "0400";
      };

      security.pki.certificateFiles = [cert];

      hjem.extraModules = [
        {
          xdg.config.files."spilltea/config.yaml".text = ''
            proxy:
              ca: /run/secrets/spilltea
          '';

          files.".local/share/spilltea/ca/mitmproxy-ca-cert.pem".source = cert;
        }
      ];
    };
}
