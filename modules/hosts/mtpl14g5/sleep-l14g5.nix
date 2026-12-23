{
  flake.modules.nixos.host-mtpl14g5 = { lib, ... }:
    let

      # see hosts/mtpl14g5/sleep.md

      # USB devices allowed to wake from sleep ("vendor:product" from lsusb)
      usbWakeAllow = [
        # "046d:c548"  # Logi Bolt receiver: spurious wakes, keep off
      ];

      # Builds one udev line that re-allows wakeup for a "vendor:product" id
      allowRule = id: 
        let p = lib.splitString ":" id; 
        in ''
          ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="${builtins.elemAt p 0}", ATTR{idProduct}=="${builtins.elemAt p 1}", ATTR{power/wakeup}="enabled"
        '';
    in {
      # Firmware quirk: GPIO pin 18 (USB-C/dock events) wakes from s2idle while docked
      boot.kernelParams = [ "gpiolib_acpi.ignore_wake=AMDI0030:00@18" ];

      # No USB device may wake the laptop, except those whitelisted above
      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", TEST=="power/wakeup", ATTR{power/wakeup}="disabled"
      '' + lib.concatMapStrings allowRule usbWakeAllow;

      # services.udev.extraRules = ''
      #   ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", TEST=="power/wakeup", ATTR{power/wakeup}="disabled"

      #   ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="xxxx", ATTR{idProduct}=="yyyy", ATTR{power/wakeup}="enabled"
      # '';

    };
}
