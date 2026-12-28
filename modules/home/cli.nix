{ ... }:
{
  flake.modules.homeManager.cli = {
    programs.bat.enable = true;
    programs.btop.enable = true;
    programs.eza.enable = true; # replaces ls, adds ll, la, lla and lt (tree)
    programs.fd.enable = true;
    # programs.fzf.enable = true; # Ctrl+R history, Ctrl+T files
    programs.micro.enable = true;
    programs.ripgrep.enable = true;

    home.sessionVariables.EDITOR = "micro"; # also for git commit
  };
}
