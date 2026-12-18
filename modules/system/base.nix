{ ... }:
{
  flake.modules.nixos.base = { pkgs, ... }: {
    boot.loader.systemd-boot.enable = true;
    boot.loader.systemd-boot.configurationLimit = 10;
    boot.loader.efi.canTouchEfiVariables = true;

    networking.networkmanager.enable = true;
    hardware.bluetooth.enable = true;

    time.timeZone = "Europe/Berlin";
    i18n.defaultLocale = "en_US.UTF-8";

    # Neo2 everywhere: desktop, TTY and the LUKS prompt in the initrd
    services.xserver.xkb = {
      layout = "de";
      variant = "neo";
    };
    console.useXkbConfig = true;
    console.earlySetup = true;

    services.fwupd.enable = true;
    zramSwap.enable = true;
    services.btrfs.autoScrub.enable = true;

    nix.settings.experimental-features = [ "nix-command" "flakes" ];
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    nixpkgs.config.allowUnfree = true;

    environment.systemPackages = with pkgs; [ git vim sbctl ];
  };
}