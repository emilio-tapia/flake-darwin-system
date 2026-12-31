{ config, pkgs, lib, user, ... }:

# Monthly housekeeping, declared instead of done by hand.
#
#   * `limpiar`            user command: package-manager caches, browser/app
#                          caches and old *user* Nix generations.
#   * launchd user agent   runs `limpiar` on day 1 of every month at 12:00.
#   * launchd daemon       (root) deletes old *system* generations and collects
#                          garbage on day 1 at 11:30. Needs root because the
#                          system profile lives in /nix/var/nix/profiles.
#
# Determinate Nix manages the store itself (`nix.enable` is unset), so
# nix-darwin's own `nix.gc.automatic` is not available here: hence the daemon.
# Determinate's built-in collector only removes store paths nothing points at;
# old generations keep pointing, so they have to be deleted explicitly.
#
# Only cache directories are touched. Profiles, history, sessions, settings and
# project files are never removed. See docs/runbooks/maintenance/limpieza.md.

let
  cfg = config.maintenance;

  # Determinate's Nix, not pkgs.nix: it must match the running daemon.
  nixBin = "/nix/var/nix/profiles/default/bin";

  limpiar = pkgs.writeShellApplication {
    name = "limpiar";
    runtimeInputs = [ pkgs.coreutils pkgs.findutils pkgs.terminal-notifier ];
    text = ''
      # Usage: limpiar [-n|--dry-run] [--notify]
      dry=0
      notify=0
      for arg in "$@"; do
        case "$arg" in
          -n|--dry-run) dry=1 ;;
          --notify) notify=1 ;;
          *) echo "uso: limpiar [-n|--dry-run] [--notify]" >&2; exit 2 ;;
        esac
      done

      # launchd starts jobs with a bare PATH; add where the tools really live.
      export PATH="$PATH:/opt/homebrew/bin:/run/current-system/sw/bin:/etc/profiles/per-user/$USER/bin:${nixBin}:/usr/bin:/bin"

      keep_days=${toString cfg.keepDays}
      lib="$HOME/Library"

      free_kb() { df -k /System/Volumes/Data | awk 'NR==2 {print $4}'; }
      say() { printf '%s  %s\n' "$(date '+%F %T')" "$*"; }
      have() { command -v "$1" >/dev/null 2>&1; }
      running() { pgrep -x "$1" >/dev/null 2>&1; }

      # run CMD...: execute, or only print it in dry-run. Never aborts the run.
      run() {
        if [ "$dry" = 1 ]; then
          say "[dry-run] $*"
        else
          say "$*"
          "$@" || say "  (falló, sigo)"
        fi
      }

      # wipe DIR...: empty a cache directory, keeping the directory itself.
      wipe() {
        local d size
        for d in "$@"; do
          [ -d "$d" ] || continue
          size=$(du -sh "$d" 2>/dev/null | cut -f1)
          if [ "$dry" = 1 ]; then
            say "[dry-run] vaciar $d ($size)"
          else
            say "vaciar $d ($size)"
            find "$d" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true
          fi
        done
      }

      # wipe_app PROCESS DIR...: same, but skipped while the app is open, so a
      # running browser never loses its cache from under it.
      wipe_app() {
        local proc=$1
        shift
        if running "$proc"; then
          say "omitido: $proc está abierto (ciérralo y repite para limpiarlo)"
          skipped="$skipped $proc"
        else
          wipe "$@"
        fi
      }

      # prune_old DAYS DIR: delete first-level entries not modified in DAYS,
      # always keeping the newest one (the build most likely still in use).
      prune_old() {
        local days=$1 d=$2 entry
        [ -d "$d" ] || return 0
        find "$d" -mindepth 1 -maxdepth 1 -mtime "+$days" -printf '%T@\t%p\n' \
          | sort -rn | cut -f2- \
          | while IFS= read -r entry; do
              if [ "$entry" = "$(newest "$d")" ]; then continue; fi
              if [ "$dry" = 1 ]; then
                say "[dry-run] borrar $entry"
              else
                say "borrar $entry"
                rm -rf "$entry" || true
              fi
            done
      }
      newest() {
        find "$1" -mindepth 1 -maxdepth 1 -printf '%T@\t%p\n' | sort -rn | head -n 1 | cut -f2-
      }

      skipped=""
      before=$(free_kb)
      say "== limpieza: inicio (libre: $((before / 1024 / 1024)) GB) =="

      # --- Nix: user generations (home-manager, nix profile) + garbage -------
      if [ -x "${nixBin}/nix-collect-garbage" ]; then
        if [ "$dry" = 1 ]; then
          say "[dry-run] nix-collect-garbage --delete-older-than ''${keep_days}d"
        else
          run "${nixBin}/nix-collect-garbage" --delete-older-than "''${keep_days}d"
        fi
      fi
      wipe "$HOME/.cache/nix"

      # --- Package managers: everything here is re-downloaded on demand ------
      if have brew; then
        if [ "$dry" = 1 ]; then run brew cleanup -n --prune=all; else run brew cleanup -s --prune=all; fi
      fi
      if have pnpm; then run pnpm store prune; fi
      wipe "$lib/Caches/pnpm"
      if have npm; then run npm cache clean --force; fi
      if have uv; then run uv cache prune; fi
      wipe "$lib/Caches/pip" "$lib/Caches/node-gyp"
      # Gradle: only the build cache. The dependency cache
      # (modules-2) is left alone; Gradle prunes it itself after 30 idle days.
      for d in "$HOME"/.gradle/caches/build-cache-*; do wipe "$d"; done

      # --- Browsers: cache folders only, never the profile -------------------
      wipe_app "Google Chrome" "$lib/Caches/Google/Chrome" "$lib/Caches/Google/Chrome-headless"
      wipe_app "Brave Browser" "$lib/Caches/BraveSoftware"
      wipe_app "thunderbird" "$lib/Caches/Thunderbird"
      wipe_app "VLC" "$lib/Caches/org.videolan.vlc"

      # --- Editors and app updaters -----------------------------------------
      cursor="$lib/Application Support/Cursor"
      wipe_app "Cursor" \
        "$lib/Caches/com.todesktop.230313mzl4w4u92.ShipIt" \
        "$cursor/CachedExtensionVSIXs" "$cursor/logs" "$cursor/Cache" \
        "$cursor/CachedData" "$cursor/Code Cache" "$cursor/GPUCache"
      wipe_app "Bruno" "$lib/Caches/bruno-updater"

      # --- Test browsers: builds older than 90 days, newest kept ----------
      # A project pinned to an old build needs `playwright install` /
      # `npx puppeteer browsers install` again after this.
      prune_old 90 "$lib/Caches/ms-playwright"
      prune_old 90 "$HOME/.cache/puppeteer/chrome"
      prune_old 90 "$HOME/.cache/puppeteer/chrome-headless-shell"

      after=$(free_kb)
      freed=$(( (after - before) / 1024 ))
      msg="Liberado: ''${freed} MB. Libre ahora: $((after / 1024 / 1024)) GB."
      if [ -n "$skipped" ]; then msg="$msg Omitido (abierto):$skipped."; fi
      say "== limpieza: fin. $msg =="

      if [ "$notify" = 1 ] && [ "$dry" = 0 ]; then
        terminal-notifier -title "Limpieza mensual" -message "$msg" >/dev/null 2>&1 || true
      fi
    '';
  };
in
{
  options.maintenance = {
    enable = lib.mkEnableOption "monthly cache cleanup and Nix garbage collection";

    keepDays = lib.mkOption {
      type = lib.types.ints.positive;
      default = 30;
      description = "Nix generations older than this many days are deleted (rollback window).";
    };
  };

  config = lib.mkIf cfg.enable {
    # `limpiar` on PATH, for running it by hand (`limpiar -n` to preview).
    environment.systemPackages = [ limpiar ];

    # User side: caches + user generations. Day 1 of each month, 12:00. If the
    # Mac is asleep then, launchd runs it at the next wake.
    launchd.user.agents.maintenance-limpiar = {
      serviceConfig = {
        ProgramArguments = [ "${limpiar}/bin/limpiar" "--notify" ];
        StartCalendarInterval = [ { Day = 1; Hour = 12; Minute = 0; } ];
        StandardOutPath = "/Users/${user}/Library/Logs/maintenance-limpiar.log";
        StandardErrorPath = "/Users/${user}/Library/Logs/maintenance-limpiar.log";
        ProcessType = "Background";
        LowPriorityIO = true;
      };
    };

    # Root side: old system generations + garbage collection, 30 min earlier.
    launchd.daemons.maintenance-nix-gc = {
      serviceConfig = {
        ProgramArguments = [
          "${nixBin}/nix-collect-garbage"
          "--delete-older-than"
          "${toString cfg.keepDays}d"
        ];
        StartCalendarInterval = [ { Day = 1; Hour = 11; Minute = 30; } ];
        StandardOutPath = "/var/log/maintenance-nix-gc.log";
        StandardErrorPath = "/var/log/maintenance-nix-gc.log";
        ProcessType = "Background";
        LowPriorityIO = true;
      };
    };
  };
}
