# "passwd-permanent": like passwd, but the new password survives the reboot.
#
# With m.impermanence, passwords come from the files in /persist/passwords and
# "passwd" only changes a copy that is gone after the next boot. This command
# updates the file and the running system.
#
# Remove this file once the passwords come from somewhere else, such as sops.
{
  flake.modules.nixos.impermanence = { config, lib, pkgs, ... }:
    let
      files = lib.filterAttrs (_: file: file != null)
        (lib.mapAttrs (_: user: user.hashedPasswordFile) config.users.users);

      # run0 where it is turned on (run0.nix), otherwise sudo
      elevate =
        if config.security.run0.enable
        then "${config.systemd.package}/bin/run0"
        else "${config.security.wrapperDir}/sudo";

      passwd-permanent = pkgs.writeShellScriptBin "passwd-permanent" ''
        set -euo pipefail

        if [ "$#" -gt 1 ]; then
          echo "Usage: passwd-permanent [user]" >&2
          exit 2
        fi

        # Changing the file needs root. Without a name, change your own password.
        if [ "$EUID" -ne 0 ]; then
          exec ${elevate} "$0" "''${1:-$USER}"
        fi
        user=''${1:-''${SUDO_USER:-root}}

        PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.mkpasswd pkgs.shadow ]}

        case "$user" in
        ${lib.concatStrings (lib.mapAttrsToList (user: file: ''
          ${lib.escapeShellArg user}) file=${lib.escapeShellArg file} ;;
        '') files)}
          *) echo "No password file is set for user '$user'." >&2; exit 1 ;;
        esac

        IFS= read -rsp "New password for $user: " new; echo
        IFS= read -rsp "Repeat it: " again; echo
        if [ -z "$new" ]; then
          echo "Empty password, nothing was changed." >&2
          exit 1
        fi
        if [ "$new" != "$again" ]; then
          echo "The passwords don't match, nothing was changed." >&2
          exit 1
        fi

        hash=$(printf '%s\n' "$new" | mkpasswd --stdin)
        case "$hash" in
          '$'*) ;;
          *) echo "Could not create the hash, nothing was changed." >&2; exit 1 ;;
        esac

        # Write a new file and swap it in, so there is never a half-written one
        umask 077
        mkdir -p "$(dirname "$file")"
        tmp=$(mktemp "$file.XXXXXX")
        trap 'rm -f "$tmp"' EXIT
        printf '%s\n' "$hash" > "$tmp"
        sync "$tmp"
        mv "$tmp" "$file"

        if printf '%s:%s\n' "$user" "$hash" | chpasswd --encrypted; then
          echo "Password for $user changed, now and for every boot."
        else
          echo "Saved in $file, but it only applies after the next boot." >&2
          exit 1
        fi
      '';
    in {
      environment.systemPackages = [ passwd-permanent ];
    };
}
