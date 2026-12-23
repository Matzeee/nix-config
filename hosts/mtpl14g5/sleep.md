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

In `modules/hosts/mtpl14g5.nix` (the host module needs `{ lib, ... }:`):

```nix
let
  # USB devices allowed to wake the laptop (vendor:product from lsusb)
  usbWakeAllow = [
    # "046d:c548"  # Logi Bolt receiver: causes spurious wakes, do NOT allow
  ];
in {
  # Firmware quirk: GPIO pin 18 (USB-C/dock events) wakes from s2idle while docked
  boot.kernelParams = [ "gpiolib_acpi.ignore_wake=AMDI0030:00@18" ];

  # No USB device may wake the laptop, except those whitelisted above
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", TEST=="power/wakeup", ATTR{power/wakeup}="disabled"
  '' + lib.concatMapStrings (id: let p = lib.splitString ":" id; in ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="${builtins.elemAt p 0}", ATTR{idProduct}=="${builtins.elemAt p 1}", ATTR{power/wakeup}="enabled"
  '') usbWakeAllow;
}
```

Parent hubs don't need whitelisting; the kernel passes wake signals up automatically.
udev rules apply on device add, so after `nixos-rebuild switch` replug the dock or reboot.

## Resulting behaviour

| Event while asleep | Wakes? |
|---|---|
| Lid open | yes |
| Laptop power button, built-in keyboard | yes |
| ThinkPad dock power button | yes |
| USB keyboard/mouse (Bolt receiver) | no (by design) |
| Unplugging the dock | no (backpack-safe) |
| Replugging the dock | no (tested; the lid LED goes steady, but the system stays asleep) |
| Plugging in a charger only | very likely no (same EC event), not tested |
| Wake-on-LAN via dock Ethernet | no (USB NIC wakeup disabled) |
| Wi-Fi / Bluetooth | no (NM disconnects Wi-Fi, WoWLAN off; BT adapter is USB and blocked) |

Closing the lid while docked with an external monitor doesn't sleep (powerdevil: "Lid action was suppressed because an external monitor is present").

## Open items / options

- **Dell dock (second location):** its power button doesn't wake ThinkPads (Dell-only feature). Options: whitelist a wired USB keyboard there (`lsusb` → add to `usbWakeAllow`), or open the lid. Allowing the Bolt receiver brings the spurious wakes back. If you try it, test with the mouse switched off to see whether the mouse is the culprit.
- **WoL via dock:** whitelist `17ef:3082` and set `networking.interfaces.<enx…>.wakeOnLan.enable = true;` (magic packet only). Test a long docked sleep afterwards for spurious wakes.
- **Unused fallbacks** if a new wake source shows up: `acpi.ec_no_wakeup=1` (EC/AC events; may also disable lid wake), `acpi_mask_gpe=0x1A`, toggling `NHI0`/`GP11` in `/proc/acpi/wakeup`.
- **Later:** `suspend-then-hibernate` once hibernation to swap is set up, for days in the backpack.
- **Unlock:** keep TPM2+PIN with the Bolt receiver (Bluetooth isn't available at the LUKS prompt). Possible future option: Nitrokey FIDO2 touch-only unlock, without leaving the key in the dock.

## When it breaks again

New dock, mouse, BIOS or kernel? Sleep while docked for >2 min, then check `cat /sys/power/pm_wakeup_irq` and the `PM: suspend` journal lines. Compare the exit timestamp with logind's `Lid opened.` If they match, the lid woke it, not a spurious source.
