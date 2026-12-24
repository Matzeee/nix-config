{ ... }:
{
  flake.modules.nixos.laptop = {
    networking.networkmanager.enable = true;
    hardware.bluetooth.enable = true;
    services.fwupd.enable = true;
    nixpkgs.config.allowUnfree = true;
  };
}
