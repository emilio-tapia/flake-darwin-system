{ config, pkgs, lib, user, hostName, ... }:

# Monthly updates: prepared automatically, applied by hand.
#
#   * launchd user agent   day 1 of every month, 13:00: `actualizar --preparar`
#                          updates flake.lock, builds the new system (so every
#                          download is already done) and sends a notification
#                          with what changes. Nothing is activated.
#   * `actualizar`         applies it: `sudo darwin-rebuild switch`.
#
# Why not an unattended root switch: the switch also runs Homebrew with
# `upgrade` and (on m4Pro) `cleanup = "zap"`, which would replace or remove apps
# while they are in use, and a failing switch would go unnoticed for a month.
#
# Determinate Nix is not a flake input in the sense that matters here: the
# daemon is upgraded with `sudo determinate-nixd upgrade`. The agent only
# reports when a newer version exists.
#
# See docs/runbooks/updates/actualizar.md.

let
  cfg = config.updates;

  # Determinate's Nix, not pkgs.nix: it must match the running daemon.
  nixBin = "/nix/var/nix/profiles/default/bin";

  actualizar = pkgs.writeShellApplication {
    name = "actualizar";
    runtimeInputs = [ pkgs.coreutils pkgs.git pkgs.nvd pkgs.gnugrep pkgs.terminal-notifier ];
    text = ''
      # Usage: actualizar [--preparar]
      #   (no flag)    update + build + show changes + switch (asks for sudo)
      #   --preparar   update + build + notify; activates nothing (launchd)
      prepare_only=0
      case "''${1:-}" in
        "") ;;
        --preparar) prepare_only=1 ;;
        *) echo "uso: actualizar [--preparar]" >&2; exit 2 ;;
      esac

      # launchd starts jobs with a bare PATH.
      export PATH="$PATH:${nixBin}:/run/current-system/sw/bin:/usr/bin:/bin"

      flake=${lib.escapeShellArg cfg.flakeDir}
      host=${lib.escapeShellArg hostName}
      state="$HOME/.local/state/nix-darwin-update"
      mkdir -p "$state"

      say() { printf '%s  %s\n' "$(date '+%F %T')" "$*"; }
      notify() {
        terminal-notifier -title "Actualización de nix-darwin" -message "$1" >/dev/null 2>&1 || true
      }
      fail() {
        say "ERROR: $1"
        if [ "$prepare_only" = 1 ]; then notify "$1 Log: ~/Library/Logs/updates-actualizar.log"; fi
        exit 1
      }

      cd "$flake" || fail "No existe $flake."

      # A lock that already differs from HEAD is an update prepared earlier
      # (or one in progress): keep it instead of moving the inputs again, so
      # what gets applied is what was announced.
      lock_was_clean=0
      if git diff --quiet -- flake.lock; then
        lock_was_clean=1
        say "nix flake update"
        nix flake update || fail "Falló nix flake update (¿sin red?)."
      else
        say "flake.lock ya tiene una actualización pendiente; no se vuelve a mover"
      fi

      say "compilando $host"
      if ! nix build ".#darwinConfigurations.$host.system" --out-link "$state/result"; then
        # Do not leave a lock that does not build.
        if [ "$lock_was_clean" = 1 ]; then git checkout -- flake.lock; fi
        fail "La actualización no compila; flake.lock restaurado, no cambió nada."
      fi

      nvd diff /run/current-system "$state/result" > "$state/diff.txt" 2>&1 || true
      changes=$(grep -c -E '^\[[A-Z.*+-]+\]' "$state/diff.txt" || true)

      # Determinate Nix is upgraded separately; only report it.
      det=""
      if command -v determinate-nixd >/dev/null 2>&1; then
        ver=$(determinate-nixd version 2>/dev/null || true)
        cur=$(printf '%s\n' "$ver" | grep -m1 'daemon version' | grep -o '[0-9][0-9.]*$' || true)
        new=$(printf '%s\n' "$ver" | grep -m1 'Latest version' | grep -o '[0-9][0-9.]*$' || true)
        if [ -n "$cur" ] && [ -n "$new" ] && [ "$cur" != "$new" ]; then
          det="Determinate Nix $cur -> $new: sudo determinate-nixd upgrade"
          say "$det"
        fi
      fi

      if [ "$prepare_only" = 1 ]; then
        if [ "$(readlink "$state/result")" = "$(readlink /run/current-system)" ]; then
          say "sin cambios"
          if [ -n "$det" ]; then notify "$det"; fi
        else
          say "listo: $changes paquetes cambian"
          notify "$changes paquetes cambian. Ejecuta: actualizar. $det"
        fi
        exit 0
      fi

      cat "$state/diff.txt"
      echo
      if [ -n "$det" ]; then echo "$det"; echo; fi
      say "aplicando (sudo darwin-rebuild switch)"
      sudo darwin-rebuild switch --flake "$flake#$host"

      if ! git diff --quiet -- flake.lock; then
        echo
        echo "flake.lock cambió: revisa y haz commit cuando confirmes que todo va bien."
      fi
    '';
  };
in
{
  options.updates = {
    enable = lib.mkEnableOption "monthly prepared updates (flake.lock + build + notification)";

    flakeDir = lib.mkOption {
      type = lib.types.str;
      default = "/Users/${user}/.config/nix-darwin";
      description = "Working copy of this flake; its flake.lock is the one updated.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ actualizar ];

    # Day 1 of each month, 13:00 (after the cleanup in maintenance.nix). If the
    # Mac is asleep then, launchd runs it at the next wake.
    launchd.user.agents.updates-preparar = {
      serviceConfig = {
        ProgramArguments = [ "${actualizar}/bin/actualizar" "--preparar" ];
        StartCalendarInterval = [ { Day = 1; Hour = 13; Minute = 0; } ];
        StandardOutPath = "/Users/${user}/Library/Logs/updates-actualizar.log";
        StandardErrorPath = "/Users/${user}/Library/Logs/updates-actualizar.log";
        ProcessType = "Background";
        LowPriorityIO = true;
      };
    };
  };
}
