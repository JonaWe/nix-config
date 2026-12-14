{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  cfg = config.myconf.services.headscale;
  headscale = inputs.nixpkgs-headscale.legacyPackages.${pkgs.stdenv.hostPlatform.system}.headscale;
in {
  options.myconf.services.headscale = {
    enable = lib.mkEnableOption "Enable headscale service";
    port = lib.mkOption {
      type = lib.types.port;
      default = 5313;
      example = 5313;
      description = "Port that is used for headscale";
    };
    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Open firewall for headscale. Port 80, 443 and 3478 for STUN.";
    };
    derp = {
      enable = lib.mkEnableOption "embedded DERP server and open STUN port";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.firewall.allowedUDPPorts = lib.mkIf cfg.derp.enable [3478];
    services.headscale = {
      enable = true;
      port = cfg.port;
      address = "127.0.0.1";
      package = headscale;
      settings = {
        server_url = "https://headscale.pinkorca.de";
        logtail.enabled = false;
        derp = lib.mkIf cfg.derp.enable {
          # this disables the public derp servers
          urls = [];
          server = {
            enabled = true;
            region_id = 999;
            region_code = "headscale";
            region_name = "Headscale Embedded DERP";
            stun_listen_addr = "0.0.0.0:3478";
          };
        };
        dns = {
          base_domain = "tail.net";
          nameservers.global = [];
          magic_dns = true;
          override_local_dns = false;
          extra_records = [
            {
              name = "*.ts.pinkorca";
              type = "A";
              value = "100.64.0.2";
            }
            {
              name = "*.ts.pinkorca";
              type = "AAAA";
              value = "fd7a:115c:a1e0::2";
            }
          ];
        };
        policy.path = pkgs.writeText "acl.json" (
          builtins.toJSON {
            groups = {
              "group:trusted" = [
                "Jona@pinkorca.de"
                "Noah@pinkorca.de"
                "Rahel@pinkorca.de"
                "Sofie@pinkorca.de"
                "Anton@pinkorca.de"
                "Johannes@pinkorca.de"
                "Niklas@pinkorca.de"
                "Aaron@pinkorca.de"
                "Ulli@pinkorca.de"
              ];
              "group:vpn" = [
                "Jona@pinkorca.de"
                "Sofie@pinkorca.de"
                "Ulli@pinkorca.de"
                "Noah@pinkorca.de"
              ];
            };
            acls = [
              {
                action = "accept";
                src = ["autogroup:member"];
                dst = ["autogroup:self:*"];
              }
              {
                action = "accept";
                src = [
                  "Infra@pinkorca.de"
                ];
                dst = [
                  "Infra@pinkorca.de:*"
                ];
              }
              {
                action = "accept";
                src = [
                  "group:trusted"
                ];
                dst = [
                  "Infra@pinkorca.de:*"
                ];
              }
              {
                action = "accept";
                src = [
                  "group:vpn"
                ];
                dst = [
                  "autogroup:internet:*"
                ];
              }
            ];
          }
        );
      };
    };

    services.nginx.virtualHosts."headscale.pinkorca.de" = {
      forceSSL = true;
      useACMEHost = "pinkorca.de";

      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString cfg.port}";
        proxyWebsockets = true;
        extraConfig = ''
          proxy_buffering off;
          proxy_read_timeout 600s;
          proxy_send_timeout 600s;
        '';
      };
    };

    environment.systemPackages = [headscale];

    sops.secrets."porkbun/api-key" = {};
    sops.secrets."porkbun/secret-api-key" = {};

    users.users.headscale.extraGroups = ["acme"];

    security.acme = {
      certs."pinkorca.de".extraDomainNames = [
        "headscale.pinkorca.de"
        "auth.pinkorca.de"
      ];
    };
  };
}
