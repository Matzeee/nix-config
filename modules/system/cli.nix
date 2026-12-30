{ ... }:
{
  # Shell and rebuild helper for matthias. The tools and abbreviations are in
  # modules/home/cli.nix and modules/home/fish.nix.
  flake.modules.nixos.cli = { config, pkgs, ... }: {
    programs.fish.enable = true;
    users.users.matthias.shell = pkgs.fish; # root keeps bash

    # "nh os switch" from any folder. Daily, "nh clean all" deletes old builds
    # and "result" links: it keeps 30 days, at least 4 builds and at most 8.
    programs.nh = {
      enable = true;
      flake = "/home/matthias/nix-config";
      clean = {
        enable = true;
        dates = "daily";
        extraArgs = "--keep-since 30d --keep 4";
      };
    };
    nix.gc.automatic = false; # replaced by nh clean, see base.nix for the rest

    systemd.services.nh-clean = {
      # nh has no upper limit, so cut the system builds down to 8 first
      preStart = "${config.nix.package}/bin/nix-env --profile /nix/var/nix/profiles/system --delete-generations +8";
      # As for nix.optimise: only on AC power and in the background. A run
      # skipped on battery is retried the next day.
      unitConfig.ConditionACPower = true;
      restartIfChanged = false;
      serviceConfig = {
        Nice = 19;
        CPUSchedulingPolicy = "idle";
        IOSchedulingClass = "idle";
      };
    };

    # programs.sniffnet.enable = true; # network traffic, graphical

    environment.systemPackages = with pkgs; [
      lsof
      # batmon   # battery details
      # netwatch # network traffic in the terminal, needs root to capture
    ];
  };
}
