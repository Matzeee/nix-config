# modules/hosts/mtpl14g5/wd15-ucsi-test.nix
{
  flake.modules.nixos.host-mtpl14g5 = { config, pkgs, ... }:
    let
      kernel = config.boot.kernelPackages.kernel;
      ucsiPatched = pkgs.stdenv.mkDerivation {
        pname = "ucsi-skip-altmodes";
        inherit (kernel) version src;
        nativeBuildInputs = kernel.moduleBuildDependencies;
        hardeningDisable = [ "pic" "format" ];
        makeFlags = kernel.moduleMakeFlags or [ ];

        # Skip GET_ALTERNATE_MODES on this ThinkPad model only
        postPatch = ''
          substituteInPlace drivers/usb/typec/ucsi/ucsi.c \
            --replace-fail '#include <linux/module.h>' \
              '#include <linux/module.h>
          #include <linux/dmi.h>' \
            --replace-fail 'if (!(con->ucsi->cap.features & UCSI_CAP_ALT_MODE_DETAILS))' \
              'if (!(con->ucsi->cap.features & UCSI_CAP_ALT_MODE_DETAILS) || dmi_match(DMI_PRODUCT_NAME, "21L50012GE"))'
        '';
        dontConfigure = true;
        buildPhase = ''
          make $makeFlags -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
            M=$PWD/drivers/usb/typec/ucsi modules
        '';
        installPhase = ''
          make $makeFlags -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
            M=$PWD/drivers/usb/typec/ucsi INSTALL_MOD_PATH=$out modules_install
        '';
      };
    in {
      specialisation.wd15-patch.configuration.boot.extraModulePackages = [ ucsiPatched ];
    };
}
