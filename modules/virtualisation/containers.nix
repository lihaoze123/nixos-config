{ config, lib, pkgs, inputs, ... }:
let
  cfg = config.my.virtualisation;
in
{
  imports = [
    inputs.kiri.nixosModules.kiri
  ];

  options.my.virtualisation = {
    docker = {
      enable = lib.mkEnableOption "Docker container engine";
      backend = lib.mkOption {
        type = lib.types.enum [ "docker" "kiri" ];
        default = "docker";
        description = "Container engine backend used when my.virtualisation.docker.enable is true.";
      };
    };
    podman.enable = lib.mkEnableOption "Podman";
    distrobox = {
      enable = lib.mkEnableOption "Distrobox";
      backend = lib.mkOption {
        type = lib.types.enum [ "docker" "podman" ];
        default = "docker";
        description = "Container manager backend used by Distrobox (kiri uses the docker CLI backend).";
      };
    };
    waydroid.enable = lib.mkEnableOption "Waydroid";
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = !cfg.distrobox.enable || cfg.distrobox.backend != "docker" || cfg.docker.enable;
          message = "my.virtualisation.distrobox.backend = \"docker\" requires my.virtualisation.docker.enable";
        }
        {
          assertion = !cfg.distrobox.enable || cfg.distrobox.backend != "podman" || cfg.podman.enable;
          message = "my.virtualisation.distrobox.backend = \"podman\" requires my.virtualisation.podman.enable";
        }
      ];
    }
    (lib.mkIf (cfg.docker.enable && cfg.docker.backend == "docker") {
      virtualisation.docker = {
        enable = true;
        rootless = { enable = true; setSocketVariable = true; };
      };
    })
    (lib.mkIf (cfg.docker.enable && cfg.docker.backend == "kiri") {
      services.kiri = {
        enable = true;
        users = [ config.my.user.name ];
      };
    })
    (lib.mkIf cfg.waydroid.enable {
      virtualisation.waydroid.enable = true;
    })
    (lib.mkIf cfg.podman.enable {
      virtualisation.podman.enable = true;
      virtualisation.containers.registries.settings.unqualified-search-registries = [
        "docker.io"
        "quay.io"
        "ghcr.io"
      ];
    })
    (lib.mkIf cfg.distrobox.enable {
      environment.systemPackages = [ pkgs.distrobox ];
      environment.variables.DBX_CONTAINER_MANAGER = cfg.distrobox.backend;
      environment.etc."distrobox/distrobox.conf".text = ''
        container_manager="${cfg.distrobox.backend}"
      '';
    })
  ];
}
