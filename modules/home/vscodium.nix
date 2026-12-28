{ ... }:
{
  flake.modules.homeManager.vscodium = { pkgs, ... }: {
    home.packages = [ pkgs.nixd ]; # Nix language server

    programs.vscodium = {
      enable = true;
      profiles.default = {
        extensions = [ pkgs.vscode-extensions.jnoortheen.nix-ide ];

        # Settings can be changed in the app, but the ones below win at every
        # rebuild
        mutableUserSettings = true;
        userSettings = {
          "nix.enableLanguageServer" = true;
          "nix.serverPath" = "nixd";
        };
      };
    };
  };
}
