{
  config,
  inputs,
  lib,
  ...
}:
let
  canonical = "cv.greensiren.co.uk";
  site = config.services.cv-site;
  hosts = [ canonical ] ++ builtins.attrNames site.profileHosts;
in
{
  imports = [ inputs.personal-website.nixosModules.default ];

  services.cv-site = {
    enable = true;
    publicOrigin = "https://${canonical}";
    profileHosts = {
      "rubenward.com" = "ruben";
      "hanseolee.com" = "hanseo";
    };
    # Reserve imported usernames before opening registration.
    signup = false;
  };

  services.nginx.virtualHosts = lib.genAttrs hosts (host: {
    enableACME = true;
    forceSSL = true;
    listen = config.services.nginx.virtualHosts.${config.services.firefly-iii.virtualHost}.listen;
    extraConfig = ''
      port_in_redirect off;
      ${lib.optionalString (host == canonical) "client_max_body_size 2m;"}
    '';
    # Inherit Host $host and X-Forwarded-Proto from recommendedProxySettings.
    locations."/".proxyPass = "http://127.0.0.1:${toString site.port}";
  });
}
