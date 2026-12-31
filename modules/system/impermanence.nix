# Keeps "/" clean: everything outside /home, /nix, /var/log and /persist is
# replaced by an empty filesystem at every boot. The paths listed below live in
# /persist and are mounted back to their usual place.
#
# Needs the subvolume names from disko-luks-btrfs.nix. Setting it up, getting a
# lost file back and undoing it: docs/impermanence.md
{ inputs, ... }:
{
  flake.modules.nixos.impermanence = { config, lib, pkgs, utils, ... }:
    let
      cfg = config.impermanence;

      rootDevice = config.fileSystems."/".device;
      rootDeviceUnit = "${utils.escapeSystemdPath rootDevice}.device";

      directories = [
        # Would hurt to lose
        { directory = "/var/lib/sbctl"; mode = "0700"; } # Secure Boot signing keys
        { directory = "/etc/NetworkManager/system-connections"; mode = "0700"; } # Wi-Fi, network profiles
        { directory = "/var/lib/bluetooth"; mode = "0700"; } # pairings
        "/var/lib/nixos" # keeps user and group IDs stable

        # Settings and small state
        "/var/lib/NetworkManager"
        "/var/lib/systemd" # timers (garbage collection, scrub), backlight, random seed
        "/var/lib/AccountsService" # user picture
        "/var/lib/fwupd"
        "/var/lib/btrfs" # when the last scrub finished
        "/var/lib/boltd" # known Thunderbolt devices
        { directory = "/var/lib/fprint"; mode = "0700"; } # fingerprints
        "/var/lib/upower" # battery history
        "/var/lib/amd-s2idle" # sleep measurements
        # Login screen: monitor arrangement, theme, keyboard
        { directory = "/var/lib/plasmalogin"; user = "plasmalogin"; group = "plasmalogin"; mode = "0750"; }

        # Only a cache, but without it "sudo nixos-rebuild" downloads all flake
        # inputs again after every boot
        { directory = "/root/.cache/nix"; mode = "0700"; }
      ];

      # Kernel parameter that skips the wipe for one boot
      keepRoot = "impermanence.keep-root";

      # Identifies this installation, for example in the journal
      machineId = "/etc/machine-id";

      paths = map (d: d.directory or d) directories ++ [ machineId ];
      passwordFiles = lib.filter (f: f != null)
        (lib.mapAttrsToList (_: u: u.hashedPasswordFile) config.users.users);
    in {
      imports = [ inputs.impermanence.nixosModules.impermanence ];

      options.impermanence.wipeRoot = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Start with an empty "/" at every boot. The previous one is kept in
          old_roots for 30 days. While this is off, the paths above already
          live in /persist, but nothing gets deleted.
        '';
      };

      config = {
        fileSystems."/persist".neededForBoot = true;

        environment.persistence."/persist" = {
          hideMounts = true; # don't show every path as a drive in Dolphin
          inherit directories;
          # An existing file can't be replaced, so only on an empty "/"
          files = lib.optional cfg.wipeRoot machineId;
        };

        # /etc/shadow is gone after every boot, so passwords come from files.
        # "passwd" has no lasting effect any more, use "passwd-permanent".
        users.mutableUsers = false;
        users.users.root.hashedPasswordFile = "/persist/passwords/root";

        # Otherwise sudo shows its introduction again after every boot
        security.sudo.extraConfig = "Defaults lecture = never";

        # Stops nixos-rebuild while something hasn't been copied to /persist
        system.preSwitchChecks.impermanence = toString (pkgs.writeShellScript "check-persist" ''
          PATH=${lib.makeBinPath [ pkgs.coreutils ]}
          failed=0

          for path in ${lib.escapeShellArgs paths}; do
            [ -e "/persist$path" ] && continue
            [ -e "$path" ] || continue
            [ -d "$path" ] && [ -z "$(ls -A "$path")" ] && continue
            echo "impermanence: not copied to /persist yet: $path"
            failed=1
          done

          for file in ${lib.escapeShellArgs passwordFiles}; do
            [ -s "$file" ] && continue
            echo "impermanence: password file is missing or empty: $file"
            failed=1
          done

          if [ "$failed" = 1 ]; then
            echo "impermanence: nothing was changed. See docs/impermanence.md"
          fi
          exit "$failed"
        '');

        # Turning wipeRoot off again: put the real file back in place
        system.activationScripts.restoreMachineId = lib.mkIf (!cfg.wipeRoot) ''
          if [ ! -s ${machineId} ] && [ -s /persist${machineId} ]; then
            cp --remove-destination /persist${machineId} ${machineId}
          fi
        '';

        # Extra boot entry that keeps the "/" of the previous boot. /persist is used
        # as always. Only a kernel parameter differs, so the entry shares kernel
        # and initrd with the normal one and needs hardly any space in /boot.
        specialisation = lib.mkIf cfg.wipeRoot {
          keep-root.configuration.boot.kernelParams = [ keepRoot ];
        };

        # Runs after the LUKS prompt and before "/" is mounted. If it fails, the
        # machine still boots, with the "/" of the previous boot.
        boot.initrd.systemd.services.wipe-root = lib.mkIf cfg.wipeRoot {
          description = "Start with an empty root filesystem";
          wantedBy = [ "initrd.target" ];
          before = [ "sysroot.mount" ];
          requires = [ rootDeviceUnit ];
          after = [
            rootDeviceUnit
            "local-fs-pre.target" # a resume from hibernation comes first
          ];
          unitConfig.DefaultDependencies = false;
          unitConfig.ConditionKernelCommandLine = "!${keepRoot}";
          serviceConfig.Type = "oneshot";
          script = ''
            top=/btrfs-top
            mkdir -p "$top"
            mount -t btrfs -o subvolid=5 ${rootDevice} "$top"
            trap 'umount "$top"' EXIT
            mkdir -p "$top/old_roots"

            # Build the new root first, so there is always one to boot from
            if [ -e "$top/@new" ]; then
              btrfs subvolume delete --recursive "$top/@new"
            fi
            btrfs subvolume create "$top/@new"
            chmod 755 "$top/@new"
            if [ -e "$top/@" ]; then
              mv -T "$top/@" "$top/old_roots/$(date +%Y-%m-%d_%H-%M-%S)"
            fi
            mv -T "$top/@new" "$top/@"

            # Delete roots older than 30 days, but always keep the last 5
            limit=$(date -d "30 days ago" +%Y-%m-%d_%H-%M-%S)
            roots=("$top"/old_roots/*)
            for ((i = 0; i < ''${#roots[@]} - 5; i++)); do
              if [[ "''${roots[i]##*/}" < "$limit" ]]; then
                btrfs subvolume delete --recursive "''${roots[i]}"
              fi
            done
          '';
        };
      };
    };
}
