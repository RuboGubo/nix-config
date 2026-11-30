{ config, inputs, pkgs, ... }:
let
  update = pkgs.writeShellApplication {
    name = "update-nix-config";
    runtimeInputs = [
      config.nix.package
      inputs.clan-core.packages.${pkgs.stdenv.hostPlatform.system}.default
      pkgs.coreutils
      pkgs.git
      pkgs.jq
      pkgs.openssh
      pkgs.systemd
    ];
    text = ''
      battery_property() {
        busctl --system --json=short get-property org.freedesktop.UPower \
          /org/freedesktop/UPower/devices/DisplayDevice org.freedesktop.UPower.Device "$1"
      }

      # UPower type 2 is a battery. Its display device reports the system charge.
      battery_type=$(battery_property Type)
      if ! jq -e '.data == 2' <<< "$battery_type" > /dev/null; then
        echo "Skipping update: no system battery detected."
        exit 0
      fi
      percentage=$(battery_property Percentage)
      if ! jq -e '.data > 60' <<< "$percentage" > /dev/null; then
        printf 'Skipping update: battery is at %s%% (must be above 60%%).\n' \
          "$(jq -r '.data' <<< "$percentage")"
        exit 0
      fi

      export GIT_SSH_COMMAND="ssh -o BatchMode=yes"
      checkout=$(mktemp -d)
      trap 'rm -rf -- "$checkout"' EXIT
      git clone --depth 1 --branch main git@gitlab.com:RuboGubo/nix-config.git "$checkout"
      cd "$checkout"

      nix flake update
      if ! git diff --quiet -- flake.lock; then
        git add flake.lock
        git commit -m "Update Flake"

        clan machines update node1 --build-host localhost --host-key-check strict
        clan machines update green-laptop --build-host localhost --host-key-check strict \
          --target-host root@localhost

        commit=$(git rev-parse --short HEAD)
        git push origin HEAD:refs/heads/main
        printf 'Updated node1 and green-laptop and pushed commit %s to main.\n' "$commit"
      else
        echo "No flake input changes. No deployment or push needed."
      fi
    '';
  };
in
{
  services.upower.enable = true;

  systemd.services.update-nix-config = {
    description = "Deploy and publish Nix flake updates";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "sshd.service" ];
    # Activating green-laptop can update this unit while it is still running.
    restartIfChanged = false;
    serviceConfig = {
      Type = "oneshot";
      User = "rubogubo";
      ExecStart = "${update}/bin/update-nix-config";
    };
  };

  systemd.timers.update-nix-config = {
    description = "Run Nix flake updates daily at 02:00";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 02:00:00";
      AccuracySec = "1s";
      Persistent = true;
    };
  };
}
