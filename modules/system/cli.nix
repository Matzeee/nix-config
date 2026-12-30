{ ... }:
{
  # Shell and rebuild helper for matthias. The tools and abbreviations are in
  # modules/home/cli.nix and modules/home/fish.nix.
  flake.modules.nixos.cli = { config, pkgs, ... }: {
    programs.fish.enable = true;
    users.users.matthias.shell = pkgs.fish; # root keeps bash

    # "nh os switch" from any folder. Daily, "nh clean all" deletes old builds
    # and "result" links: it keeps 30 days and at least 4 builds. The boot
    # menu has its own limit, see boot.nix.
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

    # Like nix.optimise. A run skipped on battery is retried the next day.
    systemd.services.nh-clean.unitConfig.ConditionACPower = true;

    # programs.sniffnet.enable = true; # network traffic, graphical

    environment.systemPackages = with pkgs; [
      lsof
      # batmon   # battery details
      # netwatch # network traffic in the terminal, needs root to capture
    ];
  };
}
