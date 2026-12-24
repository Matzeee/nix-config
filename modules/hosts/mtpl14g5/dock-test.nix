{
  flake.modules.nixos.host-mtpl14g5 = {
    specialisation.no-ucsi.configuration = {
      boot.blacklistedKernelModules = [ "ucsi_acpi" ];
    };
  };
}
