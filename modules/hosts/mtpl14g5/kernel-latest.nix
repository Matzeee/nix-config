{
  flake.modules.nixos.host-mtpl14g5 = { pkgs, ... }: {
    specialisation.kernel-7-3.configuration = {
      boot.kernelPackages = pkgs.linuxPackages_7_3;
    };
  };
}
