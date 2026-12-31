{ ... }:
{
  flake.modules.homeManager.fish = { pkgs, ... }: {
    programs.fish = {
      enable = true;

      # About 170 git abbreviations, "abbr | grep git" lists them
      plugins = [
        {
          name = "plugin-git";
          src = pkgs.fishPlugins.plugin-git.src;
        }
      ];

      # They expand when you press space or Enter, so you see the real command.
      shellAbbrs = {
        cat = "bat";

        # NixOS. nh finds ~/nix-config by itself, see modules/system/cli.nix
        ngl = "cd ~/nix-config && git pull";
        nrs = "nh os switch";   # now and at every boot
        nrb = "nh os boot";     # from the next boot on
        nrt = "nh os test";     # now, gone after a reboot
        nrd = "nh os build";    # only build and show what would change
        nrr = "nh os rollback"; # back to the previous build
        nri = "nh os info";     # list the builds
        # The same without network, with an "o" at the end
        nrso = "nh os switch --offline";
        nrbo = "nh os boot --offline";
        nrto = "nh os test --offline";
        nrdo = "nh os build --offline";
        nfu = "nix flake update --flake ~/nix-config";
        nse = "nh search";      # find a package
        nsh = {                 # try a package without installing it
          expansion = "nix shell nixpkgs#%";
          setCursor = true;
        };

        fwr = "fwupdmgr refresh";
        fwd = "fwupdmgr get-devices";
        fwu = "fwupdmgr get-updates";
      };
    };
  };
}
