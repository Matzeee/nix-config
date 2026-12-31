# Cleanup

What is deleted automatically, and when. A "build" is one NixOS generation.

| What | Kept | When it runs | Set in |
|---|---|---|---|
| Builds on disk | 30 days, but at least 5 and at most 10 | daily, on AC power | `modules/system/cli.nix` |
| Builds in the boot menu | the newest 5 | at every rebuild | `modules/system/boot.nix` |
| `result` links and direnv environments | 30 days | with the builds | `modules/system/cli.nix` |
| Snapshots of `/home` | 10 hourly, 7 daily, 4 weekly | daily | `modules/system/snapshots.nix` |
| Old copies of `/` | 30 days, but at least the last 5 | at every boot | `modules/system/impermanence.nix` |

- **Builds on disk:** `nh clean` deletes old builds, then every package nothing
  uses any more. nh has no maximum, so `nix-env` first cuts the builds down to
  10, even if they are newer than 30 days. The running build is never deleted.
- **Boot menu:** kernels and initrds are in `/boot`, which is small (1 GB on
  mtpl14g5). That is why the menu lists fewer builds than the disk keeps. Keep
  the minimum above at least as high as this limit, or the menu can list a build
  that is already deleted.
- **Duplicate files:** `nix.optimise` replaces identical files in `/nix/store`
  with hard links, daily and on AC power. btrfs compresses but does not
  deduplicate by itself.
- **Machines without the `cli` module** use `nix.gc` from
  `modules/system/base.nix` instead: weekly, 30 days, no minimum or maximum.

Preview without deleting anything (does not show the limit of 10):

```bash
sudo nh clean all --keep-since 30d --keep 5 --dry
```

Start the cleanup now (on AC power) and show what it did:

```bash
sudo systemctl start nh-clean
journalctl -u nh-clean -e
```
