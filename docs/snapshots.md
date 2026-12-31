# Snapshots of `/home`

snapper takes a read-only snapshot of `/home` every hour. They bring back files
that were deleted or overwritten by accident. They are on the same disk, so they
**don't replace a backup**. Settings: `modules/system/snapshots.nix`.

## How long they are kept

Cleanup runs once a day and keeps the first snapshot of each period:

| Period | Kept |
|---|---|
| Hours | 10 |
| Days | 7 |
| Weeks | 4 |

A snapshot takes hardly any space at first, but a deleted file only frees its
space once the last snapshot that contains it is gone, after about a month.

## Get a file back

Each snapshot is a normal folder. Copy the file out with Dolphin or:

```sh
sudo snapper -c home list                     # numbers and dates
ls /home/.snapshots/<number>/snapshot/matthias
cp -a /home/.snapshots/<number>/snapshot/matthias/<file> ~/
```

## Free space at once

```sh
sudo snapper -c home delete --sync <number>   # or a range: 10-20
```
