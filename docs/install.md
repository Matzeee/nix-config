# Install or reinstall a machine

The examples use `mtpl14g5` (ThinkPad L14 Gen 5). For another machine, do
[Add a new machine](#add-a-new-machine) first and use its name instead.

The order matters:

1. **Install without Secure Boot.** The signing keys don't exist yet, so
   `m.secureboot` has to be commented out.
2. **Turn on Secure Boot.** Create the keys, uncomment `m.secureboot`, enroll.
3. **Set up the TPM unlock.** It is tied to the Secure Boot state (PCR 7), so
   doing it earlier would be wasted.
4. **Set up impermanence.** It needs the passwords and the Secure Boot keys, so
   it comes last.

## Before you start

- **The whole disk gets erased.** Back up first.
- Not in this repo, so save it separately: your files, passwords, Wi-Fi
  networks, browser profiles, Bluetooth pairings.
- The Secure Boot keys (`/var/lib/sbctl`) are created fresh each time. Never
  commit them, this repo is public.
- Turn Secure Boot off in the BIOS, otherwise the NixOS USB stick won't start.

## 1. Install without Secure Boot

Boot the NixOS USB stick and connect to the internet. Switch to Neo before you
type a passphrase, because the LUKS prompt uses Neo later: `sudo loadkeys neo`
in a text console, or the keyboard settings on the graphical stick. Type
something visible to check.

```sh
nix-shell -p git
git clone https://github.com/Matzeee/nix-config ~/nix-config
cd ~/nix-config
lsblk -o NAME,SIZE,MODEL              # which disk is it?
ls -l /dev/disk/by-id/ | grep nvme    # its permanent name
```

Take the name that points to the whole disk (`nvme0n1`), not to a partition
(`nvme0n1p1`). Names starting with `nvme-eui.` don't show the serial number in
this public repo.

Change these lines in `modules/hosts/mtpl14g5/host-mtpl14g5.nix`:

```nix
# m.secureboot
# m.impermanence
# impermanence.wipeRoot = true;
disko.devices.disk.main.device = "/dev/disk/by-id/nvme-...";
```

With the placeholder `nvme-CHANGEME`, the next step stops with an error instead
of erasing a disk. On an installed system, the line has no effect.

Erase and format the disk. This asks for the new LUKS passphrase:

```sh
sudo nix --experimental-features "nix-command flakes" run \
  github:nix-community/disko/latest -- \
  --mode destroy,format,mount --flake .#mtpl14g5
mount | grep /mnt        # should list /mnt, /mnt/boot, /mnt/home, /mnt/nix, ...
```

Install. This asks for a root password at the end; the second command sets the
one for your user, without which you can't log in:

```sh
sudo nixos-install --flake .#mtpl14g5
sudo nixos-enter --root /mnt -c 'passwd matthias'
reboot
```

After the reboot, clone the repo to `~/nix-config` again and comment out the
same lines once more. `m.secureboot` comes back in the next section, the other
two in section 4.

## 2. Turn on Secure Boot

Create the keys:

```sh
sudo nix run nixpkgs#sbctl -- create-keys
```

Uncomment `m.secureboot`, then:

```sh
sudo nixos-rebuild switch --flake .#mtpl14g5
sudo sbctl verify
```

Everything has to be signed except the files in `/boot/EFI/nixos/`. Those are
expected to show up as not signed.

Put the BIOS into Setup Mode:

```sh
systemctl reboot --firmware-setup
```

On ThinkPads: Security > Secure Boot > turn it on, choose **Reset to Setup
Mode**, save with F10. Do **not** choose "Clear All Secure Boot Keys", it also
deletes the list of blocked boot loaders.

Back in NixOS, enroll the keys and reboot. Keep `--microsoft`, because some
hardware needs those keys to start:

```sh
sudo sbctl enroll-keys --microsoft
reboot
```

```sh
bootctl status        # should say: Secure Boot: enabled (user)
```

## 3. Set up the TPM unlock

Only after Secure Boot is enabled. This asks for the LUKS passphrase and a new
PIN:

```sh
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-with-pin=yes \
  --tpm2-pcrs=7 /dev/disk/by-partlabel/disk-main-luks
```

The passphrase keeps working as a fallback. Don't remove it.

If the PIN stops working after a BIOS update or a Secure Boot change, start
with the passphrase and run the same command with `--wipe-slot=tpm2` added.

## 4. Set up impermanence

Uncomment `m.impermanence`, add `impermanence.wipeRoot = false;` and follow
[impermanence.md](impermanence.md#set-it-up). Skip folders in the copy command
that don't exist yet.

## 5. Check

- The LUKS prompt accepts the PIN, and the passphrase as well.
- `bootctl status` says Secure Boot is enabled.
- `systemctl --failed` is empty.
- On `mtpl14g5`: `modinfo -n ucsi_acpi` contains `updates` (dock patch), and
  the laptop stays asleep on the dock for more than 2 minutes.
- `git status` in `~/nix-config` is clean and pushed.

## Add a new machine

1. Copy `modules/hosts/mtpl14g5/host-mtpl14g5.nix` to
   `modules/hosts/<name>/host-<name>.nix`. Replace `mtpl14g5` everywhere in it,
   and set `system.stateVersion` to the NixOS release you install.
2. Don't copy the other files in that folder. They work around problems of the
   ThinkPad L14 Gen 5 (sleep, Dell dock, second kernel). Delete the line
   `hardware.dellWd15Patch.enable` too.
3. Pick the modules:

   | Module | For |
   |---|---|
   | `m.base` | every machine |
   | `m.boot` | machines that boot via UEFI |
   | `m.disko-luks-btrfs`, `m.btrfs` | one encrypted disk, set `disko.devices.disk.main.device` |
   | `m.impermanence` | with `m.disko-luks-btrfs`, after the first install, see [impermanence.md](impermanence.md) |
   | `m.laptop`, `m.laptop-power` | laptops; charge limits for ThinkPads |
   | `m.desktop-kde`, `m.home-manager` | desktops |
   | `m.secureboot` | after the first install |

4. Replace the `hw.common-*` lines with ones that fit the hardware. The
   nixos-hardware repo may have a profile for the exact model.
5. On the new machine, started from the USB stick, create the hardware file:

   ```sh
   mkdir -p modules/hosts/<name>
   nixos-generate-config --no-filesystems --show-hardware-config \
     > modules/hosts/<name>/_hardware-configuration.nix
   ```

6. Run `git add -A`. Nix ignores files that git doesn't know.
