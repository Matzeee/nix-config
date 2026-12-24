{
  flake.modules.nixos.host-mtpl14g5 = { pkgs, ... }: {
    specialisation.latest-kernel.configuration = {
      boot.kernelPackages = pkgs.linuxPackages_latest;
    };
  };
}
