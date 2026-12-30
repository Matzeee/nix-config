{ ... }:
{
  # Shell and rebuild helper for matthias. The tools and abbreviations are in
  # modules/home/cli.nix and modules/home/fish.nix.
  flake.modules.nixos.cli = { pkgs, ... }: {
    programs.fish.enable = true;
    users.users.matthias.shell = pkgs.fish; # root keeps bash

    # "nh os switch" from any folder. Weekly, "nh clean all" deletes old builds
    # and "result" links: it keeps what is newer than 4 days, and at least 3.
    programs.nh = {
      enable = true;
      flake = "/home/matthias/nix-config";
      clean = {
        enable = true;
        extraArgs = "--keep-since 4d --keep 3";
      };
    };
    nix.gc.automatic = false; # replaced by nh clean, see base.nix for the rest

    # programs.sniffnet.enable = true; # network traffic, graphical

    environment.systemPackages = with pkgs; [
      lsof
      # batmon   # battery details
      # netwatch # network traffic in the terminal, needs root to capture
    ];
  };
}
