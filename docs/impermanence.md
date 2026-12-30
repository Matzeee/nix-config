# Impermanence: an empty `/` at every boot

With `m.impermanence`, everything outside `/home`, `/nix`, `/var/log` and
`/persist` starts empty at every boot. What the system has to remember lives in
`/persist`; the list is in
[`modules/system/impermanence.nix`](../modules/system/impermanence.nix).

`/home` is not touched. KDE settings, SSH keys, KWallet and Firefox stay as
they are and need no entry in the list.

The previous `/` is not deleted right away. It moves to `old_roots` on the same
disk and stays there for 30 days (the last 5 stay even longer).

## Set it up

Two parts, each with its own reboot. Part 1 deletes nothing. Continue with part
2 only when everything works after part 1.

### Part 1: move the data to `/persist`

1. Take a snapshot. It is never deleted automatically:

   ```sh
   sudo mount -o subvolid=5 /dev/mapper/cryptroot /mnt
   sudo btrfs subvolume snapshot -r /mnt/@ /mnt/@before-impermanence
   sudo umount /mnt
   ```

2. Save the current passwords as hashes, so they stay the same:

   ```sh
   sudo sh -c 'umask 077; mkdir -p /persist/passwords
   for u in matthias root; do
     getent shadow $u | cut -d: -f2 > /persist/passwords/$u
   done'
   sudo grep -c '^\$' /persist/passwords/matthias    # has to print 1
   ```

3. Copy the data. Open a root shell first with `run0`, otherwise it asks for the
   password for every folder. It should print nothing:

   ```sh
   for p in /var/lib/{sbctl,bluetooth,nixos,NetworkManager,systemd,fwupd,upower,amd-s2idle,plasmalogin,AccountsService} \
     /etc/NetworkManager/system-connections /etc/machine-id /root/.cache/nix
   do cp -a --parents "$p" /persist/ || echo "FAILED: $p"; done
   ```

4. Build with `impermanence.wipeRoot = false;` and reboot. Use `boot`, not
   `switch`, so nothing changes under running programs. If something is missing
   in `/persist`, the command stops, names it and changes nothing:

   ```sh
   sudo nixos-rebuild boot --flake .#mtpl14g5
   reboot
   ```

5. Check:

   ```sh
   findmnt /var/lib/sbctl      # SOURCE contains @persist
   sudo sbctl verify           # signed, except the files in /boot/EFI/nixos/
   systemctl --failed          # empty
   ```

   Also: login and `sudo` accept the password, Wi-Fi connects, Bluetooth
   devices connect.

If something is wrong, choose the previous entry in the boot menu.

### Part 2: turn on the wipe

1. In the host file, set `impermanence.wipeRoot = true;`.
2. Again with `boot`, not `switch`:

   ```sh
   sudo nixos-rebuild boot --flake .#mtpl14g5
   reboot
   ```

3. Check that it worked, then repeat the checks from part 1:

   ```sh
   sudo touch /wipe-test && reboot
   ls /wipe-test               # after the reboot: No such file or directory
   ```

After a few weeks without problems, delete the snapshot:

```sh
sudo mount -o subvolid=5 /dev/mapper/cryptroot /mnt
sudo btrfs subvolume delete --recursive /mnt/@before-impermanence
sudo umount /mnt
```

## Keep one more path

Do this **before** the next reboot when new software stores something outside
`/home`, for example in `/var/lib/<name>`:

1. Copy it: `sudo cp -a --parents /var/lib/<name> /persist/`
2. Add it to `directories` in `modules/system/impermanence.nix`.
3. `sudo nixos-rebuild boot --flake .#mtpl14g5` and reboot. It stops if step 1
   was forgotten.

To see what isn't kept:

```sh
sudo find / -xdev -type f -not -path '/tmp/*' -not -path '/var/cache/*'
```

## Skip the wipe once

Choose the `keep-root` entry in the boot menu. It starts with the `/` of the
previous boot and is otherwise identical: `/persist` is used as always, and
changes to Wi-Fi or passwords are kept. The next normal boot wipes again.

Useful when a reboot is due before new data in `/var/lib` was copied to
`/persist`, or to look at what a crashed system left in `/`.

To check which one is running:

```sh
grep -o impermanence.keep-root /proc/cmdline    # prints nothing after a normal boot
```

## Get a lost file back

```sh
sudo mount -o subvolid=5 /dev/mapper/cryptroot /mnt
sudo ls /mnt/old_roots                             # one folder per boot, UTC
sudo cp -a /mnt/old_roots/<date>/path/to/file .
sudo umount /mnt
```

## Change a password

`passwd` only lasts until the next reboot or rebuild. Instead:

```sh
passwd-permanent          # your own password
passwd-permanent root     # another user's
```

It applies at once, no rebuild needed. Test it with `run0 true` before
closing the terminal. If KWallet asks for a password after the next login, give
it the new one too: System Settings > KDE Wallet > open the wallet manager >
Change Password.

The command comes from `modules/system/passwd-permanent.nix`. Delete that file
once the passwords come from somewhere else, such as sops-nix.

## Undo it

**Only stop the wipe:** set `impermanence.wipeRoot = false;`, run
`sudo nixos-rebuild boot --flake .#mtpl14g5` and reboot. Nothing gets deleted
any more. This is usually enough.

**Remove it completely:** first stop the wipe as above and reboot. Then copy the
data back below the mounts:

```sh
sudo mount -o subvol=@ /dev/mapper/cryptroot /mnt
sudo cp -a /persist/etc /persist/var /persist/root /mnt/
sudo umount /mnt
```

Comment out `m.impermanence` and `impermanence.wipeRoot` in the host file, build
with `boot` and reboot. Delete the contents of `/persist` only after everything
works.

**Go back to the state before part 1:** in a running system, whichever still
boots:

```sh
sudo mount -o subvolid=5 /dev/mapper/cryptroot /mnt
sudo mv /mnt/@ /mnt/@broken
sudo btrfs subvolume snapshot /mnt/@before-impermanence /mnt/@
sudo umount /mnt
```

Reboot and choose a boot entry from before part 1. `/home` stays as it is now.
The menu only lists the newest 5 builds. Builds older than 30 days are deleted,
except for the newest 4. (The old `/` copies in `old_roots` are separate.)
