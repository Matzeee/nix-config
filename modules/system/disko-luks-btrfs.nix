{ inputs, ... }:
{
  flake.modules.nixos.disko-luks-btrfs = {
    imports = [ inputs.disko.nixosModules.disko ];

    disko.devices.disk.main = {
      type = "disk";
      # "device" is set in each machine's host file
      # device = "/dev/disk/by-id/nvme-CHANGEME";
      # device = "/dev/nvme0n1";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "2G"; # only used when formatting; mtpl14g5 was installed with 1G
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };
          luks = {
            size = "100%";
            content = {
              type = "luks";
              name = "cryptroot";
              settings.allowDiscards = true;
              content = {
                type = "btrfs";
                extraArgs = [ "-f" ];
                subvolumes =
                  let
                    opts = [ "compress=zstd" "noatime" ];
                  in
                  {
                    "@" = { mountpoint = "/"; mountOptions = opts; };
                    "@home" = { mountpoint = "/home"; mountOptions = opts; };
                    "@nix" = { mountpoint = "/nix"; mountOptions = opts; };
                    "@log" = { mountpoint = "/var/log"; mountOptions = opts; };
                    "@persist" = { mountpoint = "/persist"; mountOptions = opts; };
                    # Empty for now; holds a swapfile later (no compression)
                    "@swap" = { mountpoint = "/swap"; mountOptions = [ "noatime" ]; };
                  };
              };
            };
          };
        };
      };
    };
  };
}
