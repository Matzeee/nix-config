{ ... }:
{
  # run0 replaces sudo. It gets root rights through systemd and polkit instead
  # of a setuid program.
  flake.modules.nixos.run0 = {
    security.run0.enable = true;
    security.sudo.enable = false;
    security.run0.enableSudoAlias = true; # "sudo ..." still works, through run0

    # Otherwise nh picks the alias
    environment.variables.NH_ELEVATION_STRATEGY = "run0";
  };
}
