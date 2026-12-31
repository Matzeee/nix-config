{ ... }:
{
  flake.modules.nixos.laptop = {
    networking.networkmanager.enable = true;
    hardware.bluetooth.enable = true;
    services.fwupd.enable = true;
    services.hardware.bolt.enable = true; # Thunderbolt docks, with a page in KDE's settings
    boot.tmp.useTmpfs = true; # /tmp in RAM, takes up to half of it when full
    nixpkgs.config.allowUnfree = true;
  };
}
