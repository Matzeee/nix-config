{ inputs, config, ... }:
let
  m = config.flake.modules.nixos;
  hw = inputs.nixos-hardware.nixosModules;
in
{
  flake.modules.nixos.host-mtpl14g5 = {
    imports = [
      m.base
      m.boot
      m.laptop
      m.disko-luks-btrfs
      m.btrfs
      m.snapshots
      m.laptop-power
      m.fingerprint
      m.desktop-kde
      m.update-reminder
      m.failure-warning
      m.home-manager
      m.cli
      m.run0
      m.secureboot   # comment out for a first install, see docs/install.md
      m.impermanence # comment out for a first install, see docs/install.md

      # No L14 Gen 5 profile exists in nixos-hardware; generic modules instead.
      # (lenovo-thinkpad-l14-amd targets the first-generation L14 AMD.)
      hw.common-cpu-amd
      hw.common-cpu-amd-pstate
      hw.common-gpu-amd
      hw.common-pc-laptop
      hw.common-pc-ssd

      ./_hardware-configuration.nix
    ];

    networking.hostName = "mtpl14g5";

    # The disk to erase and format. Only used for a new installation: an
    # installed system finds its partitions by label and ignores this path.
    # Before a reinstall, put in the real name, see docs/install.md.
    disko.devices.disk.main.device = "/dev/disk/by-id/nvme-CHANGEME";

    # Keeps the picture on the Dell WD15 dock. Comment out for the original driver.
    hardware.dellWd15Patch.enable = true;

    # true: start with an empty "/" at every boot. Turn on only after part 1 of
    # docs/impermanence.md. Belongs to m.impermanence, comment out both together.
    #impermanence.wipeRoot = false;
    impermanence.wipeRoot = true;

    users.users.matthias = {
      isNormalUser = true;
      hashedPasswordFile = "/persist/passwords/matthias"; # see docs/impermanence.md
      extraGroups = [ "wheel" "networkmanager" ];
    };

    system.stateVersion = "26.11";
  };

  flake.nixosConfigurations.mtpl14g5 = inputs.nixpkgs.lib.nixosSystem {
    modules = [ m.host-mtpl14g5 ];
  };
}
