{ ... }:
{
  # For every machine, servers included
  flake.modules.nixos.base = { lib, pkgs, ... }: {
    time.timeZone = "Europe/Berlin";
    i18n.defaultLocale = "en_US.UTF-8";

    # Neo2 everywhere: desktop, TTY and the LUKS prompt in the initrd
    services.xserver.xkb = {
      layout = "de";
      variant = "neo";
    };
    console.useXkbConfig = true;
    console.earlySetup = true;

    # Compressed swap in RAM. The size follows each machine's memory (50 % by
    # default). A host can turn it off with "zramSwap.enable = false;".
    zramSwap.enable = lib.mkDefault true;

    nix.settings.experimental-features = [ "nix-command" "flakes" ];
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };

    environment.systemPackages = with pkgs; [ git vim ];
  };
}