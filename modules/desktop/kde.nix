{ ... }:
{
  flake.modules.nixos.desktop-kde = { pkgs, ... }: {
    services.desktopManager.plasma6.enable = true;
    services.displayManager.plasma-login-manager.enable = true;
    services.displayManager.defaultSession = "plasma"; # Wayland session

    environment.systemPackages = with pkgs.kdePackages; [
      filelight    # shows what uses the disk space
      plasma-disks # warns when the SSD is about to fail
      # Discover, for firmware updates, comes with services.fwupd
    ];

    # Phone: files, clipboard, notifications. Opens ports 1714-1764.
    # programs.kdeconnect.enable = true;

    # services.printing.enable = true; # also persist /var/lib/cups

    # Audio: PipeWire with PulseAudio and ALSA compatibility
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
  };
}