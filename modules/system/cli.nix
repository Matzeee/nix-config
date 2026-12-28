{ ... }:
{
  # Shell and rebuild helper for matthias. The tools and abbreviations are in
  # modules/home/cli.nix and modules/home/fish.nix.
  flake.modules.nixos.cli = { pkgs, ... }: {
    programs.fish.enable = true;
    users.users.matthias.shell = pkgs.fish; # root keeps bash

    # "nh os switch" from any folder. Old builds are deleted by nix.gc in
    # base.nix, so programs.nh.clean stays off.
    programs.nh = {
      enable = true;
      flake = "/home/matthias/nix-config";
    };

    # programs.sniffnet.enable = true; # network traffic, graphical

    environment.systemPackages = with pkgs; [
      lsof
      # batmon   # battery details
      # netwatch # network traffic in the terminal, needs root to capture
    ];
  };
}
