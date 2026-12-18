{ ... }:
{
  flake.modules.nixos.desktop-kde = {
    services.desktopManager.plasma6.enable = true;
    services.displayManager.plasma-login-manager.enable = true;
    services.displayManager.defaultSession = "plasma"; # Wayland session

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