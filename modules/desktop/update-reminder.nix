{ inputs, ... }:
{
  # Desktop reminder when the running system was built from an old nixpkgs.
  # Nothing is updated by itself. To update: nix flake update, then rebuild.
  flake.modules.nixos.update-reminder = { pkgs, ... }:
    let
      remindAfterDays = 14;
    in {
      systemd.user.services.update-reminder = {
        description = "Remind to update nixpkgs";
        unitConfig.ConditionUser = "!@system"; # not on the login screen
        serviceConfig.Type = "oneshot";
        path = with pkgs; [ coreutils libnotify ];
        script = ''
          days=$(( ($(date +%s) - ${toString inputs.nixpkgs.lastModified}) / 86400 ))
          [ "$days" -ge ${toString remindAfterDays} ] || exit 0
          notify-send --app-name="System updates" --icon=system-software-update \
            "Time to update NixOS" \
            "This system uses packages from $days days ago. Run: nix flake update, then rebuild."
        '';
      };

      # 10 minutes after login, then once a day
      systemd.user.timers.update-reminder = {
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        timerConfig = {
          OnActiveSec = "10min";
          OnUnitActiveSec = "1d";
        };
      };
    };
}
