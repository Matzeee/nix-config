{ ... }:
{
  # Shell and rebuild helper for matthias. The tools and abbreviations are in
  # modules/home/cli.nix and modules/home/fish.nix.
  flake.modules.nixos.cli = { config, pkgs, ... }: {
    programs.fish.enable = true;
    users.users.matthias.shell = pkgs.fish; # root keeps bash

    # "nh os switch" from any folder. Daily, "nh clean all" deletes old builds
    # and "result" links: it keeps 30 days, but at least 5 and at most 10
    # builds. Summary of all limits: docs/cleanup.md
    programs.nh = {
      enable = true;
      flake = "/home/matthias/nix-config";
      clean = {
        enable = true;
        dates = "daily";
        extraArgs = "--keep-since 30d --keep 5";
      };
    };
    environment.variables.NH_ASK = "1"; # confirm before applying

    nix.gc.automatic = false; # replaced by nh clean, see base.nix for the rest

    systemd.services.nh-clean = {
      # nh has no option for a maximum
      preStart = "${config.nix.package}/bin/nix-env --profile /nix/var/nix/profiles/system --delete-generations +10";
      # Like nix.optimise. A run skipped on battery is retried the next day.
      unitConfig.ConditionACPower = true;
    };

    # programs.sniffnet.enable = true; # network traffic, graphical

    environment.systemPackages = with pkgs; [
      lsof
      # batmon   # battery details
      # netwatch # network traffic in the terminal, needs root to capture
    ];
  };
}
