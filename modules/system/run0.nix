{ ... }:
{
  # run0 gets root rights through systemd and polkit instead of a setuid program
  flake.modules.nixos.run0 = {
    security.run0.enable = true;

    # Step 2: replace sudo. Only after "run0 id" works in KDE and in a TTY
    # (Ctrl+Alt+F3). The alias keeps "sudo ..." working, but through run0.
    # security.sudo.enable = false;
    # security.run0.enableSudoAlias = true;
  };
}
