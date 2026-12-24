{ ... }:
{
  # For machines that boot via UEFI. secureboot.nix replaces systemd-boot with
  # lanzaboote, which still uses the settings below.
  flake.modules.nixos.boot = {
    boot.loader.systemd-boot.enable = true;
    boot.loader.systemd-boot.configurationLimit = 10;
    boot.loader.efi.canTouchEfiVariables = true;
  };
}
