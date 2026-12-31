{ ... }:
{
  # Hourly read-only snapshots of /home, to get deleted or overwritten files
  # back. They are on the same disk, so this does not replace a backup.
  # Needs /home to be a btrfs subvolume, see disko-luks-btrfs.nix.
  #
  # How to restore a file, and how long snapshots are kept: docs/snapshots.md
  flake.modules.nixos.snapshots = {
    services.snapper = {
      persistentTimer = true; # catch up after the machine was off
      configs.home = {
        SUBVOLUME = "/home";
        TIMELINE_CREATE = true;
        TIMELINE_CLEANUP = true; # off by default: nothing would be deleted

        # Deleted files take up space until their last snapshot is gone, so
        # nothing is kept much longer than a month
        TIMELINE_LIMIT_HOURLY = 10;
        TIMELINE_LIMIT_DAILY = 7;
        TIMELINE_LIMIT_WEEKLY = 4;
        TIMELINE_LIMIT_MONTHLY = 0;
        TIMELINE_LIMIT_YEARLY = 0;
      };
    };

    # snapper expects this subvolume. Readable without root; the home folders
    # inside keep their own permissions.
    systemd.tmpfiles.rules = [ "v /home/.snapshots 0755 root root -" ];
  };
}
