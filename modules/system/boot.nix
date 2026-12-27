{ ... }:
{
  # For machines that boot via UEFI. secureboot.nix replaces systemd-boot with
  # lanzaboote, which still uses the settings below.
  flake.modules.nixos.boot = {
    boot.loader.systemd-boot.enable = true;
    # Every build with a new kernel or initrd takes up space in /boot
    boot.loader.systemd-boot.configurationLimit = 5;
    boot.loader.efi.canTouchEfiVariables = true;
  };
}
