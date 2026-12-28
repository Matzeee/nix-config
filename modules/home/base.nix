{ inputs, config, ... }:
{
  flake.modules.homeManager.base = {
    home.stateVersion = "26.11";
    programs.git = {
      enable = true;
      settings = {
        user = {
          name = "Matzeee";
          email = "6171490+Matzeee@users.noreply.github.com";
        };
        log.follow = true;         # git log on one file follows renames
        diff.renames = "copies";   # also detect copies, not only renames
      };
    };
  };

  flake.modules.nixos.home-manager = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];
    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      users.matthias.imports = [
        config.flake.modules.homeManager.base
        config.flake.modules.homeManager.cli
        config.flake.modules.homeManager.firefox
        config.flake.modules.homeManager.fish
        config.flake.modules.homeManager.vscodium
      ];
    };
  };
}
