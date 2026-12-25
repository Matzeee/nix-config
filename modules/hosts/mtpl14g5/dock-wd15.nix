# Dell WD15 dock: keep the picture on the external screens.
#
# About a second after plugging in, the kernel's USB-C driver (ucsi_acpi) asks
# the laptop's firmware which video modes the dock offers. This firmware returns
# nothing and drops the picture. The kernel already skips the question on Dell
# XPS laptops; the patch adds this ThinkPad to that list.
#
# Only the small USB-C driver is rebuilt, not the whole kernel. It follows
# boot.kernelPackages, so every boot entry gets a driver for its own kernel.
#
# Remove this file and the patch once the kernel knows this laptop itself.
{
  flake.modules.nixos.host-mtpl14g5 = { config, lib, pkgs, ... }:
    let
      kernel = config.boot.kernelPackages.kernel;
      kernelBuild = "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build";

      ucsi = pkgs.stdenv.mkDerivation {
        pname = "ucsi-thinkpad-l14g5";
        inherit (kernel) version src;
        patches = [ ./ucsi-thinkpad-l14g5.patch ];

        nativeBuildInputs = kernel.moduleBuildDependencies;
        hardeningDisable = [ "pic" "format" ];
        dontConfigure = true;

        buildPhase = ''
          make -C ${kernelBuild} \
            M=$PWD/drivers/usb/typec/ucsi modules
        '';
        installPhase = ''
          make -C ${kernelBuild} \
            M=$PWD/drivers/usb/typec/ucsi INSTALL_MOD_PATH=$out modules_install
        '';
      };
    in {
      assertions = [
        {
          assertion = lib.versionAtLeast kernel.version "6.18.69";
          message = "dock-wd15.nix needs Linux 6.18.69 or newer. Run: nix flake update nixpkgs";
        }
      ];

      boot.extraModulePackages = [ ucsi ];
    };
}
