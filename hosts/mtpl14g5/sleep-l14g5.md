# mtpl14g5: s2idle sleep / wakeup notes

Host: ThinkPad L14 Gen 5 (21L50012GE), Ryzen 7 PRO 7735U, BIOS R2IET45W 1.45, EC 1.34, kernel 6.18, NixOS 26.11, KDE Plasma.
Investigated: 2026-12-21.

## Problem

Sleep (s2idle, no S3 on this platform) woke up again a few seconds after being entered, **only when docked** on the ThinkPad Thunderbolt 3 Dock. Undocked sleep worked fine.

## Diagnosis

Tool: `nix run nixpkgs#amd-debug-tools -- test --count 3 --force`
(`--force` is needed because the unsigned `autofs4` module taints the kernel (8192), which is harmless on NixOS.)

Useful while debugging:

```sh
echo 1 | sudo tee /sys/power/pm_debug_messages     # verbose wake reasons in dmesg
cat /sys/power/pm_wakeup_irq                       # IRQ of the last wake
cat /proc/acpi/wakeup                              # ACPI wake sources (echo NAME > it to toggle)
grep . /sys/bus/usb/devices/*/power/wakeup         # USB devices allowed to wake
journalctl -b -k | grep -E "PM: suspend (entry|exit)"
```

Important: use test cycles longer than ~10 s (e.g. 120 s). The spurious wake came after ~8–9 s, so short cycles looked like they passed.

Two independent wake sources while docked:

1. **GPIO pin 18** (`AMDI0030:00`, IRQ 7 / pinctrl_amd): fires on USB-C/dock events. It's listed as a wake pin in the firmware (_AEI) but has no event handler.
2. **Logi Bolt receiver** (`046d:c548`, on the dock): sends spurious USB wake events → XHC on the USB4 block (GP19, root port 00:08.3) → GPE 0x1A / PCIe PME (IRQ 9, then IRQ 39).

Ruled out: dock Ethernet (`17ef:3082`) and dock USB audio (`17ef:30cf`), whose wakeup was already disabled.

## Fix

In `modules/hosts/mtpl14g5/sleep-l14g5.nix`:

- Kernel parameter `gpiolib_acpi.ignore_wake=AMDI0030:00@18` (pin 18).
- udev rules, in this order:
  1. Disable wakeup for every USB device.
  2. Re-enable it for each device in `usbWakeAllow`.
  3. Re-enable it for **keyboard-only** devices (boot-keyboard interface 03/01/01 and no boot-mouse interface 03/01/02), unless they're in `usbWakeDeny`. A small script checks the interfaces on `add` (devices present at boot) and `bind` (devices plugged in later). Combo receivers (Bolt, Unifying, 2.4 GHz keyboard+mouse sets) have a mouse interface, so they stay blocked.

The internal keyboard, TrackPoint and touchpad aren't USB (PS/2 via the EC, I2C), so the rules don't affect them.
Parent hubs don't need whitelisting; the kernel passes wake signals up automatically.
After `nixos-rebuild switch`, replug the device or reboot, or run `sudo udevadm trigger --subsystem-match=usb --action=add`.

Show which USB devices may wake:

```sh
for w in $(grep -l enabled /sys/bus/usb/devices/*/power/wakeup); do
  d=${w%/power/wakeup}
  echo "$(cat $d/idVendor):$(cat $d/idProduct) $(cat $d/product 2>/dev/null)"
done
```

## Adding a device to the allow or deny list

Use the allow list for devices that should wake but aren't keyboard-only, e.g. a keyboard with a built-in TrackPoint/touchpad, or a gaming keyboard. Use the deny list for keyboard-only devices that cause spurious wakes.

1. **Find the ID:** run `lsusb`, plug in the device, run it again. The new line's `ID vvvv:pppp` is the ID. If the device has a built-in hub, use the device's line, not the hub's.
2. **Quick test (optional, lost on replug):**
   ```sh
   d=$(dirname $(grep -l pppp /sys/bus/usb/devices/*/idProduct))
   echo enabled | sudo tee $d/power/wakeup
   ```
   Sleep for 2–3 minutes without touching anything, then press a key. `journalctl -b -k | grep -E "PM: suspend (entry|exit)" | tail -2` should show an exit only when you pressed the key. An exit after a few seconds means spurious wakes: put it on the deny list instead. If a key press doesn't wake it at all, the dock probably doesn't pass wake signals through; compare on a laptop port.
3. **Add it** in `modules/hosts/mtpl14g5/sleep-l14g5.nix`:
   ```nix
   usbWakeAllow = [
     "vvvv:pppp"  # <model>, why
   ];
   ```
   (or the same in `usbWakeDeny`)
4. **Apply and check:** `sudo nixos-rebuild switch --flake .#mtpl14g5`, replug the device, then run the loop above.

Entries match the model (vendor:product) on every port and dock. `usbWakeAllow` wins over the keyboard-only check; `usbWakeDeny` only blocks the keyboard-only check.

## Resulting behaviour

| Event while asleep | Wakes? |
|---|---|
| Lid open | yes |
| Laptop power button, built-in keyboard | yes |
| ThinkPad dock power button | yes |
| USB keyboard/mouse (Bolt receiver) | no (by design) |
| Keyboard-only USB devices (wired keyboards) | yes, unless in `usbWakeDeny` |
| Other USB devices in `usbWakeAllow` | yes |
| Unplugging the dock | no (backpack-safe) |
| Replugging the dock | no (tested; the lid LED goes steady, but the system stays asleep) |
| Plugging in a USB device | very likely no (hub wakeup disabled), not tested |
| Plugging in a charger only | very likely no (same EC event), not tested |
| Wake-on-LAN via dock Ethernet | no (USB NIC wakeup disabled) |
| Wi-Fi / Bluetooth | no (NM disconnects Wi-Fi, WoWLAN off; BT adapter is USB and blocked) |

Closing the lid while docked with an external monitor doesn't sleep (powerdevil: "Lid action was suppressed because an external monitor is present").

## Open items / options

- **Dell dock (second location):** its power button doesn't wake ThinkPads (Dell-only feature). Options: a wired USB keyboard there (allowed automatically as keyboard-only; test it), or open the lid. Allowing the Bolt receiver brings the spurious wakes back. If you try it, test with the mouse switched off to see whether the mouse is the culprit.
- **WoL via dock:** whitelist `17ef:3082` and set `networking.interfaces.<enx…>.wakeOnLan.enable = true;` (magic packet only). Test a long docked sleep afterwards for spurious wakes.
- **Unused fallbacks** if a new wake source shows up: `acpi.ec_no_wakeup=1` (EC/AC events; may also disable lid wake), `acpi_mask_gpe=0x1A`, toggling `NHI0`/`GP11` in `/proc/acpi/wakeup`.
- **Later:** `suspend-then-hibernate` once hibernation to swap is set up, for days in the backpack.
- **Unlock:** keep TPM2+PIN with the Bolt receiver (Bluetooth isn't available at the LUKS prompt). Possible future option: Nitrokey FIDO2 touch-only unlock, without leaving the key in the dock.

## When it breaks again

New dock, mouse, BIOS or kernel? Sleep while docked for >2 min, then check `cat /sys/power/pm_wakeup_irq` and the `PM: suspend` journal lines. Compare the exit timestamp with logind's `Lid opened.` If they match, the lid woke it, not a spurious source.
