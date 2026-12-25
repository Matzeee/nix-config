{ ... }:
{
  flake.modules.nixos.laptop-power = {
    services.power-profiles-daemon.enable = false;
    services.tlp = {
      enable = true;
      pd.enable = true; # tlp-pd: keeps KDE's power-profile switcher working
      settings = {
        START_CHARGE_THRESH_BAT0 = 75;
        STOP_CHARGE_THRESH_BAT0 = 80;
      };
    };
  };
}