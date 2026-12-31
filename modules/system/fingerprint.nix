{ ... }:
{
  # Fingerprint reader, only to unlock the screen. Add a finger in System
  # Settings > Users, or with "fprintd-enroll".
  flake.modules.nixos.fingerprint = {
    services.fprintd.enable = true;

    # Not for every password prompt: logging in with a finger leaves KWallet
    # locked, and other prompts would wait for the finger before they accept
    # a password. KDE's lock screen takes both at once and stays enabled.
    services.fprintd.enablePam = false;

    # Also for run0 and other admin prompts in KDE:
    # security.pam.services.polkit-1.fprintAuth = true;
  };
}
