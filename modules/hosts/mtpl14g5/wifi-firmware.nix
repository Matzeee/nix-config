# linux-firmware 20261224 breaks Wi-Fi on Qualcomm WCN6855 cards (ath11k), so
# this stays on the release before it. Delete this file once it is fixed:
# https://github.com/NixOS/nixpkgs/issues/608412
{
  flake.modules.nixos.host-mtpl14g5 = { lib, pkgs, ... }: {
    nixpkgs.overlays = [
      (final: prev: {
        linux-firmware = prev.linux-firmware.overrideAttrs {
          version = "20261124";
          src = final.fetchFromGitLab {
            owner = "kernel-firmware";
            repo = "linux-firmware";
            tag = "20261124";
            hash = "sha256-7iWet8RejUgm9L2oiZkUiWoW7NvtKZ+fBaVDFgGLcnM=";
          };
          # Version nixpkgs would use, for the reminder below
          passthru.nixpkgsVersion = prev.linux-firmware.version;
        };
      })
    ];

    warnings = lib.optional (lib.versionOlder "20261224" pkgs.linux-firmware.nixpkgsVersion)
      "nixpkgs has a newer linux-firmware (${pkgs.linux-firmware.nixpkgsVersion}). Check if wifi-firmware.nix is still needed.";
  };
}
