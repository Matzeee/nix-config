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

    # Emergency reboot via Alt+PrtSc + S, U, B (QWERTZ positions):
    # only sync (16), remount read-only (32), reboot/poweroff (128).
    # Process-killing (64) stays off so the lock screen can't be killed.
    boot.kernel.sysctl."kernel.sysrq" = 176;

    nix.settings.experimental-features = [ "nix-command" "flakes" ];
    # Machines with the cli module clean up with nh instead
    nix.gc = {
      automatic = lib.mkDefault true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    # Hard-links identical files in the store. btrfs only compresses, it doesn't
    # deduplicate by itself. Runs daily in the background, only on AC power.
    nix.optimise.automatic = true;

    environment.systemPackages = with pkgs; [ git ];
  };
}
