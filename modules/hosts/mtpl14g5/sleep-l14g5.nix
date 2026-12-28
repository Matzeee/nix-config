{
  flake.modules.nixos.host-mtpl14g5 = { lib, pkgs, ... }:
    let
      # see hosts/mtpl14g5/sleep.md

      # Always allowed to wake, even if not keyboard-only ("vendor:product" from lsusb)
      usbWakeAllow = [ ];

      # Never allowed, even if keyboard-only
      usbWakeDeny = [
        "046d:c548"  # Logi Bolt receiver: spurious wakes
      ];

      vid = id: builtins.elemAt (lib.splitString ":" id) 0;
      pid = id: builtins.elemAt (lib.splitString ":" id) 1;

      allowRule = id: ''
        ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="${vid id}", ATTR{idProduct}=="${pid id}", ATTR{power/wakeup}="enabled"
      '';
      denyRule = id: ''
        ACTION=="add|bind", SUBSYSTEM=="usb", ATTR{idVendor}=="${vid id}", ATTR{idProduct}=="${pid id}", GOTO="usb_wake_end"
      '';

      # Enables wakeup if the device has a boot-keyboard interface (03/01/01)
      # and no boot-mouse interface (03/01/02). Combo receivers have both.
      kbdOnlyWake = pkgs.writeShellScript "usb-kbd-only-wake" ''
        dev="/sys$1"
        kbd=0; mouse=0
        for i in "$dev"/*:*; do
          [ -r "$i/bInterfaceClass" ] || continue
          [ "$(cat "$i/bInterfaceClass")" = 03 ] || continue
          [ "$(cat "$i/bInterfaceSubClass")" = 01 ] || continue
          case "$(cat "$i/bInterfaceProtocol")" in
            01) kbd=1 ;;
            02) mouse=1 ;;
          esac
        done
        if [ "$kbd" = 1 ] && [ "$mouse" = 0 ]; then
          echo enabled > "$dev/power/wakeup"
        fi
      '';
    in {
      # Firmware quirk: GPIO pin 18 (USB-C/dock events) wakes from s2idle while docked
      boot.kernelParams = [ "gpiolib_acpi.ignore_wake=AMDI0030:00@18" ];

      services.udev.extraRules =
        # 1. No USB device may wake the laptop ...
        ''
          ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", TEST=="power/wakeup", ATTR{power/wakeup}="disabled"
        ''
        # 2. ... except explicitly allowed devices ...
        + lib.concatMapStrings allowRule usbWakeAllow
        # 3. ... and keyboard-only devices, unless denied.
        + lib.concatMapStrings denyRule usbWakeDeny
        + ''
          ACTION=="add|bind", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", TEST=="power/wakeup", RUN+="${kbdOnlyWake} %p"
          LABEL="usb_wake_end"
        '';
    };
}
