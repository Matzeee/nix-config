{ ... }:
{
  # Load next to disko-luks-btrfs. Needs at least one mounted btrfs filesystem.
  flake.modules.nixos.btrfs = {
    services.btrfs.autoScrub.enable = true; # monthly
  };
}
