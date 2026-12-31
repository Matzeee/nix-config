{ ... }:
{
  # Load next to disko-luks-btrfs. Needs at least one mounted btrfs filesystem.
  #
  # Scrub: reads everything once a month and checks it against its checksums.
  # Only starts on mains power. If it gets interrupted (sleep, shutdown), it is
  # tried again a few hours later instead of a month later.
  #
  # Desktop warning if btrfs has counted errors or no scrub has finished for
  # 45 days. Look closer with: sudo btrfs scrub status / ; sudo btrfs device stats /
  # Once the cause is fixed: sudo btrfs device stats --reset /
  # Try the warning out:     sudo touch /var/lib/btrfs/test-warning
  #                          sudo systemctl start btrfs-health
  flake.modules.nixos.btrfs = { lib, pkgs, ... }:
    let
      scrubAfterDays = 30;
      warnAfterDays = 45;

      state = "/var/lib/btrfs"; # also where btrfs keeps its own scrub status
    in {
      services.btrfs.autoScrub = {
        enable = true;
        fileSystems = [ "/" ]; # covers all subvolumes
        interval = "*-*-* 00/4:00:00"; # only looks whether a scrub is due
      };
      systemd.timers."btrfs-scrub@".timerConfig.AccuracySec = lib.mkForce "10min";

      systemd.services."btrfs-scrub@" = {
        unitConfig.ConditionACPower = true;
        serviceConfig = {
          # Interrupted, for example by sleep. Not a failure, it is tried again
          SuccessExitStatus = 1;
          # Skip while the last finished scrub is recent
          ExecCondition = pkgs.writeShellScript "btrfs-scrub-due" ''
            PATH=${lib.makeBinPath [ pkgs.coreutils ]}
            last=$(stat -c %Y ${state}/last-scrub 2>/dev/null || echo 0)
            [ $(( $(date +%s) - last )) -ge $(( ${toString scrubAfterDays} * 86400 )) ]
          '';
          # Exit status 0: fine, 3: finished with uncorrectable errors,
          # anything else: did not finish
          ExecStopPost = pkgs.writeShellScript "btrfs-scrub-record" ''
            PATH=${lib.makeBinPath [ pkgs.coreutils ]}
            [ "$EXIT_CODE" = exited ] || exit 0
            case "$EXIT_STATUS" in
              0) rm -f ${state}/scrub-errors; touch ${state}/last-scrub ;;
              3) touch ${state}/scrub-errors ${state}/last-scrub ;;
            esac
          '';
        };
      };

      systemd.services.btrfs-health = {
        description = "Warn about btrfs errors and overdue scrubs";
        path = with pkgs; [ btrfs-progs coreutils libnotify util-linux ];
        serviceConfig = {
          Type = "oneshot";
          StateDirectory = "btrfs";
        };
        script = ''
          problems=()

          if [ -e ${state}/test-warning ]; then
            rm ${state}/test-warning
            problems+=("This is only a test.")
          fi

          if [ -e ${state}/scrub-errors ]; then
            problems+=("The last scrub found damaged data that could not be repaired.")
          fi

          if ! btrfs device stats --check / > /dev/null; then
            problems+=("btrfs has counted disk errors. Details: sudo btrfs device stats /")
          fi

          # Before the first scrub, count from the first time this ran
          [ -e ${state}/first-check ] || touch ${state}/first-check
          last=$(stat -c %Y ${state}/last-scrub 2>/dev/null || stat -c %Y ${state}/first-check)
          days=$(( ($(date +%s) - last) / 86400 ))
          if [ "$days" -ge ${toString warnAfterDays} ]; then
            problems+=("No scrub has finished for $days days. Plug in the charger for a while.")
          fi

          [ "''${#problems[@]}" -gt 0 ] || exit 0
          text=$(printf '%s\n' "''${problems[@]}")
          echo "$text" # for the journal

          # Tell everyone who is logged in to a desktop
          for bus in /run/user/*/bus; do
            [ -S "$bus" ] || continue
            uid=$(stat -c %u "$bus")
            DBUS_SESSION_BUS_ADDRESS="unix:path=$bus" timeout 10 \
              setpriv --reuid="$uid" --regid="$(stat -c %g "$bus")" --clear-groups \
              notify-send --urgency=critical --app-name=btrfs --icon=drive-harddisk \
              "Problem with the disk" "$text" || true
          done
        '';
      };

      systemd.timers.btrfs-health = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "10min";
          OnUnitActiveSec = "6h";
        };
      };
    };
}
