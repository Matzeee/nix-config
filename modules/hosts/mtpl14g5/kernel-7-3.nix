{
  flake.modules.nixos.host-mtpl14g5 = { pkgs, ... }: {
    # Extra boot entry with a newer kernel. Not needed, 6.18 works with the dock.
    # specialisation.kernel-7-3.configuration = {
    #   boot.kernelPackages = pkgs.linuxPackages_7_3;
    # };
  };
}
