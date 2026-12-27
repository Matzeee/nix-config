{ ... }:
{
  flake.modules.nixos.laptop = {
    networking.networkmanager.enable = true;
    hardware.bluetooth.enable = true;
    services.fwupd.enable = true;
    boot.tmp.useTmpfs = true; # /tmp in RAM, takes up to half of it when full
    nixpkgs.config.allowUnfree = true;
  };
}
