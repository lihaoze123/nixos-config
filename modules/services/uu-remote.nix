{ config, lib, inputs, ... }:
let
  cfg = config.my.services.uuRemote;
in
{
  imports = [
    inputs.uu-remote-linux.nixosModules.default
  ];

  options.my.services.uuRemote = {
    enable = lib.mkEnableOption "NetEase UU Remote host (uu-remote-linux)";
  };

  config = lib.mkIf cfg.enable {
    nixpkgs.overlays = [ inputs.uu-remote-linux.overlays.default ];

    services.uu-remote-linux = {
      enable = true;
      uinput.enable = true;
      settings.UU_DESKTOP_BACKEND = "wayland";
    };
  };
}
