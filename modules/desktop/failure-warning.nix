{ ... }:
{
  # Desktop warning when a system service has failed, for example the cleanup,
  # the snapshots or the scrub. Looks every 15 minutes and reports each failure
  # once per login. Look closer with: systemctl --failed ; journalctl -b -u <name>
  #
  # Try it out: sudo systemd-run --unit=test-failure false
  #             systemctl --user start failure-warning
  #             sudo systemctl reset-failed test-failure
  flake.modules.nixos.failure-warning = { config, pkgs, ... }: {
    systemd.user.services.failure-warning = {
      description = "Warn about failed system services";
      unitConfig.ConditionUser = "!@system"; # not on the login screen
      serviceConfig.Type = "oneshot";
      path = [ config.systemd.package pkgs.coreutils pkgs.gnugrep pkgs.libnotify ];
      script = ''
        seen=$XDG_RUNTIME_DIR/failure-warning
        touch "$seen"

        failed=$(systemctl list-units --failed --plain --no-legend --full)
        new=()
        ids=()
        while read -r unit _; do
          [ -n "$unit" ] || continue
          # The ID changes with every start, so a second failure is reported again
          id="$unit $(systemctl show --property=InvocationID --value -- "$unit")"
          if ! grep -qxF -- "$id" "$seen"; then
            new+=("$unit")
            ids+=("$id")
          fi
        done <<< "$failed"

        [ "''${#new[@]}" -gt 0 ] || exit 0
        notify-send --urgency=critical --app-name="System services" --icon=dialog-warning \
          "A background job failed" \
          "$(printf '%s\n' "''${new[@]}" "Details: systemctl --failed")"
        printf '%s\n' "''${ids[@]}" >> "$seen" # only once the warning was shown
      '';
    };

    systemd.user.timers.failure-warning = {
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      timerConfig = {
        OnActiveSec = "2min";
        OnUnitActiveSec = "15min";
      };
    };
  };
}
