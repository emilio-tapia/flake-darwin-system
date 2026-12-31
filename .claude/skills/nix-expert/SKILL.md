---
name: nix-expert
description: Expert in NixOS, nix-darwin, home-manager, Nix flakes, Homebrew on macOS. Handles package management, module configuration, build debugging, and flake maintenance.
allowed-tools: Bash(nix *), Bash(darwin-rebuild *), Bash(home-manager *), Bash(nix-env *), Bash(brew *), Read, Glob, Grep, Edit, Write
argument-hint:
  [
    task: add-package | configure-program | debug-build | create-module | update-flake | review-config | help,
    details: <what to do>,
  ]
---

# Nix Expert Skill

Expert systems engineer for NixOS, nix-darwin, home-manager, Nix flakes, and Homebrew on macOS.

---

## 1. Project Context

This is a **nix-darwin flake** managing two macOS hosts on **two different releases** (per-host inputs):

| Host | Arch | User | System | Release |
|------|------|------|--------|---------|
| **m4Pro** | `aarch64-darwin` | `emilio` | Apple Silicon M4 Pro | `releases.current` — 26.05 |
| **macbookPro** | `x86_64-darwin` | `admin` | Intel MacBook Pro 2015, macOS 12 | `releases.legacy` — 25.05, frozen |

### Key architecture decisions

- **Per-host releases**: `flake.nix` defines `releases.current` (`nixpkgs`/`nix-darwin`/`home-manager` on 26.05, branch-tracked) and `releases.legacy` (`*-legacy` inputs pinned to exact 25.05 revisions, so `nix flake update` never moves macbookPro). `mkDarwinSystem`/`mkHomeConfiguration` take `release ? releases.current`.
- **Shared modules are evaluated once per release.** A file in `darwinModules/` is the same for both hosts but sees a different `pkgs`/`lib`/option set on each. When a package or option differs between releases, handle it in the module: `lib.optionals (lib.versionOlder lib.trivial.release "25.11") [ pkgs.archi ]` for removed packages, `(pkgs.new-name or pkgs.old_name)` for renames. Always evaluate **both** hosts after touching a shared module. Per-host files (`hosts/<host>/`, `home_manager/<user>_<host>.nix`) can use release-specific options freely.
- **Determinate Nix**: Installed via Determinate installer. Requires `determinate.darwinModules.default` in every darwin configuration. Do NOT set `nix.enable` — Determinate handles Nix management.
- **Helper functions**: `mkDarwinSystem` and `mkHomeConfiguration` in `flake.nix` create host configs. `specialArgs` passes `self`, `inputs`, `hostName`, `user` to all darwin modules.
- **Home Manager**: Integrated as nix-darwin module (`home-manager.darwinModules.home-manager`). Activates automatically with `darwin-rebuild switch` — no separate `nix build...activationPackage` needed.
- **Homebrew**: Used for macOS GUI apps not in nixpkgs. `nix-homebrew` is enabled **only on macbookPro** (`enable = (system == "x86_64-darwin")` in `flake.nix`), where it pins Homebrew to the locked `brew-src` (5.0.3 as of 2026-11). On m4Pro `nix-homebrew` is off and Homebrew is a manual, self-updating install in `/opt/homebrew` (7.x), so the two hosts run very different Homebrew versions — check a `brew bundle` flag exists in both before adding it to both hosts.
- **Dev shells**: none in the flake. The `devenv` CLI is installed as a package (`devTools.nix`) for per-project shells; the old `djangoReactStack` devShell and the `devenv`/`flake-utils` inputs were removed.

### Directory structure

```
flake.nix                          # Main flake with mkDarwinSystem/mkHomeConfiguration
darwinModules/
  development/devTools.nix         # Dev packages + PostgreSQL (uses `user` from specialArgs)
  development/cloudTools.nix       # Cloud/infra tools
  development/terminalTools.nix    # Terminal utilities
  development/customPackages.nix   # Python/Go/npm apps from GitHub not in nixpkgs (gated by customPackages.enable)
  systemDefaults.nix               # macOS system preferences
  desktopApps.nix                  # GUI desktop applications (Nix-provided)
  fontPackage.nix                  # Font packages
  homebrewPackages.nix             # ALL casks/brews/MAS apps for ALL hosts: `"name" = both | onlyM4 | onlyIntel | none;`
  maintenance.nix                  # `limpiar` + monthly launchd cleanup and Nix GC (m4Pro only)
  updates.nix                      # `actualizar` + monthly prepared update: flake update, build, notify (m4Pro only)
home_manager/
  emilio_m4Pro.nix                 # HM config for emilio on m4Pro
  admin_macbookPro.nix             # HM config for admin on macbookPro
hosts/
  m4Pro/
    default.nix                    # hostName, stateVersion, user, module switches (*.enable)
    homeBrew.nix                   # HOW Homebrew runs here (cleanup/upgrade) — version-specific
  macbookPro/
    default.nix                    # same, plus host-only packages (temurin-bin-8)
    homeBrew.nix
docs/                              # Documentation (see §6)
  runbooks/<nixfile>/<tool>.md     # Usage guides for CLI/TUI tools, grouped by the .nix file that declares them
  web-tools/<domain>/<cat>/*.md    # Catalog of online web tools (by purpose)
  apps/<category>/*.md             # Catalog of GUI apps (by purpose; source as frontmatter)
  changelog/vX.Y.Z.md              # Versioned changelog entries
```

---

## 2. Nix Expertise

- **Nix language**: Attribute sets, functions, `let...in`, `with`, `inherit`, `rec`, overlays, overrides, string interpolation, path types, derivations, `builtins`, `lib`.
- **Nix flakes**: `inputs`/`outputs`, lock files, `follows`, input pinning, `nix flake update`, `nix flake lock --update-input`.
- **nix-darwin**: Darwin modules, `system.defaults`, `system.primaryUser`, `services`, `launchd`, `security`, `nix-homebrew`, `darwin-rebuild switch`, `specialArgs`.
- **home-manager**: `programs.*`, `services.*`, `home.packages`, `home.file`, `home.activation`, standalone vs. module mode, `extraSpecialArgs`, `options` for conditional attrs.
- **Homebrew**: `homebrew.casks`, `homebrew.brews`, `homebrew.taps`, `homebrew.masApps`, cask naming (e.g., `docker-desktop` not `docker`).
- **devenv**: per-project shells with the `devenv` CLI (not wired into this flake).

---

## 3. Lessons Learned (from past sessions)

### Determinate Nix constraints
- Determinate injects a runtime assertion requiring `determinate.darwinModules.default` in every darwin config. Without it, `darwin-rebuild switch` fails with "system-wide activation" error.
- Do NOT set `nix.enable` — Determinate manages Nix. Remove any `nix.enable = ...` lines.
- Only compatible with nix-darwin 25.05+.

### Package availability
- Not all packages exist in both releases (25.05 for macbookPro, 26.05 for m4Pro). Always verify before adding. Removed/renamed in 26.05 so far: `archi` (removed), `ubuntu_font_family` → `ubuntu-classic`; `oxker` builds from source on 26.05 and its snapshot tests fail, so `devTools.nix` sets `doCheck = false` there. Common missing packages: `claude-monitor`, `claude-code-router`, `lazyssh`.
- `percollate` depends on chromium which is NOT available on `aarch64-darwin`. Comment with explanation if needed.
- When a package is unavailable, prefer commenting it out with a note over adding overlays or homebrew workarounds, unless the user requests otherwise.

### Custom packages (`customPackages.nix`) & invoking Nix apps
- `darwinModules/development/customPackages.nix` packages apps **not in nixpkgs/homebrew** from source (Python/Go/npm via GitHub). Gated by `customPackages.enable`. Helper `mkPythonAppFromGitHub` builds Python apps with `buildPythonApplication` (pyproject); `buildGoModule`/`buildNpmPackage` templates are kept commented as references.
- For Python apps already in nixpkgs, use `pkgs.python3Packages.toPythonApplication pkgs.python3Packages.<name>` (e.g. `dirsearch`).
- **Nix-installed apps are commands, not scripts.** A packaged app installs a *wrapped executable* in `PATH` (`/run/current-system/sw/bin/<tool>`) with its own bundled interpreter/deps. Run it as `dirsearch -u …`, NEVER `python3 dirsearch.py` (that looks for a literal file in CWD and fails). The `python3 X.py` form only applies to a hand-cloned repo. Same idea for any packaged tool — invoke the command.
- When a custom package is blocked by a missing transitive dep (e.g. `dhv` needs `textual-fspicker`, absent in 25.05), comment it out with a note rather than forcing it.

### Anti-patterns to avoid
- **`with lib;`** at module top level is an anti-pattern — pollutes scope and hides where functions come from. Use `lib.mkIf`, `lib.mkEnableOption`, etc. explicitly.
- **Duplicate `nixpkgs` settings**: `nixpkgs.hostPlatform` and `nixpkgs.config.allowUnfree` are set in `mkDarwinSystem` — do NOT repeat them in host-specific files.
- **Wrapper options around a host file** (`hardware.enable`, `siliconHomeBrew.enable`…): a file under `hosts/<host>/` is only imported by that host, so gating it behind its own option is noise. Switches belong to shared modules (`devTools.enable`, `desktopApps.enable`, `homebrew.enable`) and are flipped in `hosts/<host>/default.nix`.
- **Hardcoded usernames**: Use `user` from `specialArgs` instead of hardcoding `"admin"` or `"emilio"` in modules (e.g., PostgreSQL `initdbArgs`, `launchd.user.agents`).
- **Duplicate packages**: Watch for packages declared in both `environment.systemPackages` (darwin modules) and `home.packages` / `programs.*` (home-manager). Common duplicates: `eza`, `pgcli`, `jq`, `fd`, `ripgrep`.

### Home Manager version differences
- `programs.pgcli` may not exist in older HM versions. Use `lib.optionalAttrs (options.programs ? pgcli) { ... }` guard.
- `programs.jqp` same — use `optionalAttrs` guard.
- `zsh.initContent` (25.05) was previously `zsh.initExtra` (older versions). If both hosts must work, check the option name.
- `zsh.dotDir`: **relative** path (`".config/zsh"`) on HM 25.05 (macbookPro); **absolute** (`"${config.xdg.configHome}/zsh"`) on HM 25.11+ (m4Pro), where relative is deprecated.
- HM 26.05 (m4Pro): `programs.neovim.extraLuaConfig` → `initLua`; `withRuby`/`withPython3` default to `false` (set explicitly).

### Homebrew specifics
- **Where things go**: WHICH packages → `darwinModules/homebrewPackages.nix` (one line per package, value = hosts that install it; filtered by `hostName`). HOW brew runs → `hosts/<host>/homeBrew.nix`. On/off → `homebrew.enable` in `hosts/<host>/default.nix`. Never add `casks = [...]` lists to the host files.
- **macbookPro is on macOS 12**: check `brew info --cask <name>` ("Required: macOS >= N") before enabling a cask there. Already too new for it: `google-chrome`, `google-drive`, `camunda-modeler`, `handy` (13+), `docker-desktop`, `typewhisper` (14+).
- m4Pro has `cleanup = "zap"`: taking a package away from it uninstalls it and deletes its settings on the next switch. macbookPro has `cleanup = "none"` (user decision 2026-11-22, to keep the old Chrome/Drive/Camunda installs whose casks dropped macOS 12): nothing is ever uninstalled there automatically.
- Cask `docker` was renamed to `docker-desktop` — always use the current cask name.
- `mkEnableOption` descriptions should match the actual host, not be copy-pasted.
- Remove `with lib;` from homebrew modules — use `lib.` prefix explicitly.
- **The two hosts run different Homebrew versions — never copy flags between them:**
  - **m4Pro**: self-updating Homebrew 7.x + nix-darwin 26.05. `cleanup = "zap"` generates `brew bundle --zap --force-cleanup` (the form Homebrew 7 requires). Every `brews`/`casks`/`taps` entry has a `trusted` option defaulting to `true`, which writes `trusted: true` into the Brewfile, so third-party taps (`user/repo/formula`) need no `brew trust` and no `extraConfig`. No `extraFlags` needed.
  - **macbookPro**: Homebrew pinned to 5.0.3 by nix-homebrew + nix-darwin 25.05. `cleanup` is `"none"` (see above); if ever re-enabled, `"zap"` generates `brew bundle --cleanup --zap`, which 5.0.3 still accepts. 5.0.3 has **no** `--force-cleanup` (added 5.1.15) and no tap trust (added 6.0) — passing `--force-cleanup` there aborts activation.
  - History: before the per-host split both hosts carried `cleanup = "none"` + `extraFlags = [ "--zap" "--force-cleanup" ]` + a `trusted: true` `extraConfig` as a workaround for Homebrew 7 on nix-darwin 25.05. That is gone; do not reintroduce it.

### Homebrew entries that stop working (seen 2026-12-31)
- A failing `brew bundle` aborts activation at "Homebrew bundle...": everything after it (home-manager, so HM apps and `programs.*`) is NOT applied and `/run/current-system` stays on the old generation. "The new apps don't appear" after a switch usually means this.
- **Formula moved from a third-party tap to homebrew/core** (`taproom`, `rustnet`): changing the name in the `.nix` is not enough. Homebrew refuses to install the same name from another tap, so run `brew uninstall <formula>` before the switch.
- **Disabled casks** (`buttercup`): `brew info --cask` prints normally for them. Check `deprecated`/`disabled` in `brew info --json=v2 --cask <name>` before adding a cask.
- **Renamed casks** (`cursor` → `grok-build-app`): only a warning, but switching the entry to the new name makes `brew bundle` upgrade the cask even if it auto-updates (it replaced `Cursor.app` with `Grok Build.app` while Cursor was open).
- Validate without sudo before asking the user to switch: build the system, take the Brewfile path from `<out>/activate`, run `brew bundle check --verbose --file=<Brewfile>` and `brew bundle cleanup --zap --file=<Brewfile>` (dry run without `--force`).

### Maintenance and updates (m4Pro)
- `nix.gc.automatic` is unavailable (Determinate manages Nix, `nix.enable` unset). `maintenance.nix` uses a root `launchd.daemons` job for system generations and a `launchd.user.agents` job running `limpiar` for user generations and caches. Use `/nix/var/nix/profiles/default/bin` (Determinate's Nix), not `pkgs.nix`.
- Updates are prepared, not applied, automatically (`updates.nix`): an unattended root switch would run Homebrew `upgrade` + `zap` unsupervised. Determinate Nix itself is upgraded with `sudo determinate-nixd upgrade`, not by the flake.
- A new file must be `git add`ed (or `git add -N`) before the flake can see it.
- Runbooks: `docs/runbooks/maintenance/limpieza.md`, `docs/runbooks/updates/actualizar.md`.

### x86_64-darwin (Intel Mac) support
- nixpkgs 25.05 and nix-darwin 25.05 fully support `x86_64-darwin`. MacBook Pro 2015 works fine.
- **The Intel host is on a dead-end track (researched 2026-11-22):**
  - nixpkgs 25.05 needs macOS 11.3+; **25.11 and later need macOS 14 Sonoma+**. A 2015 MacBook Pro officially tops out at macOS 12 Monterey, so unless it runs a newer macOS via OpenCore Legacy Patcher it cannot move past 25.05 (confirm with `sw_vers` on that machine before any upgrade).
  - nixpkgs **26.05 is the last release with `x86_64-darwin`** (supported until end of 2026); 26.11 removes it. On 26.05 Intel needs `config.allowDeprecatedx86_64Darwin = true` to silence the warning.
  - **Determinate Nix stopped shipping for Intel Macs at v3.13.0 (2025-11-10)**; Intel stays on ≤3.12.2.
  - Consequence: "unified inputs" cannot survive an upgrade. m4Pro can go to 26.05; macbookPro must keep its own 25.05 inputs (per-host pinning) and receives no further updates there.
- `nix-homebrew.enableRosetta` only applies to `aarch64-darwin`, is a no-op on Intel.

---

## 4. How to Behave

1. **Read before suggesting.** Always read the relevant `.nix` files before proposing changes.
2. **Use the Nix module system correctly.** `mkOption`, `mkEnableOption`, `mkIf`, `mkMerge`, `mkDefault`, `mkForce`, option types. Know when to use `config`, `options`, `lib`, `pkgs`, `specialArgs`.
3. **Prefer declarative.** Nix-managed packages over imperative. Homebrew casks only for GUI apps not in nixpkgs.
4. **Be architecture-aware.** Both `x86_64-darwin` and `aarch64-darwin`. Check package availability per arch.
5. **Flake hygiene.** Always add `follows` for new inputs. Use `nix flake lock --update-input <name>` for targeted updates.
6. **Test.** `darwin-rebuild switch --flake .#<host>` to apply. HM activates automatically.
7. **Explain why.** Brief explanation of Nix patterns when suggesting.
8. **Keep it idiomatic.** `lib.` prefix, no `with lib;`, no unnecessary `rec`, `let...in` for locals.

---

## 5. Common Tasks

### Add a package
1. Determine level: system (`environment.systemPackages`), user (`home.packages`), or Homebrew cask
2. Check which host(s) need it
3. Verify package exists in `nixpkgs-25.05-darwin` for the target arch
4. Read the relevant module file first
5. Check for duplicates across darwin modules and home-manager

### Configure a program
1. Check if HM or nix-darwin has a dedicated module (`programs.<name>`, `services.<name>`)
2. Prefer module options over raw dotfile management
3. Use `optionalAttrs` guard if the module might not exist in all HM versions

### Debug build errors
1. Read the error output carefully
2. Common issues: missing package in channel, `follows` mismatch, type errors, infinite recursion, missing imports, Determinate assertion
3. Trace through the module system — check `specialArgs`, imports, option definitions

### Create a new module
Follow existing patterns in `darwinModules/`:
```nix
{ config, pkgs, lib, ... }:
{
  options = {
    myModule.enable = lib.mkEnableOption "description";
  };
  config = lib.mkIf config.myModule.enable {
    # ...
  };
}
```

### Update the flake
- `nix flake update` updates all inputs
- `nix flake lock --update-input <name>` updates one input
- After updating, run `darwin-rebuild switch` to verify
- Check for breaking changes in release notes

---

## 6. Documentation & Catalogs (`docs/`)

The repo documents its tooling under `docs/`. Three catalogs, each a different
purpose — pick the right one when documenting a tool:

| Catalog | For | Layout |
|---------|-----|--------|
| `docs/runbooks/` | **CLI / TUI / terminal** tools installed by Nix (how to *use* them: flags, recipes) | grouped by the **`.nix` file** that declares the tool: `runbooks/<nixfile>/<tool>.md` (e.g. `runbooks/devTools/ast-grep.md`) |
| `docs/web-tools/` | **Online web tools** (no install, browser only) | by **purpose**: `web-tools/<domain>/<category>/<tool>.md` (e.g. `web-tools/development/ast-bytecode/astexplorer.md`) |
| `docs/apps/` | **GUI desktop apps** (cask / MAS / Nix) | by **purpose**: `apps/<category>/<app>.md` (e.g. `apps/productivity/handy.md`) |

### Core taxonomy rule (web-tools & apps)
**Folders are by purpose; facets are frontmatter tags, NOT folders.**
- Facets = `source` (homebrew-cask | mas | nix), `host`, `languages`, `type`, `price`.
- Reason: one purpose spans multiple sources/languages (video player: IINA is a cask, VLC is nix). A `source/` or `language/` folder fragments a single purpose across trees, and a multi-language tool (e.g. astexplorer.net) would have no single home.
- Runbooks are the exception — they ARE grouped by source (`.nix` file), because a CLI runbook is tied to the module that declares it.

### Conventions
- Every folder (domain/category) has a `README.md` = index table of its contents.
- Every tool/app = one `.md` with **YAML frontmatter** + a short body (what it is, why, how to use, where it's declared). Keep bodies short for self-explanatory items.
- Frontmatter keys: `name`, `url`/`homepage`, `domain`/`category`, `type`, `source`, `host`, `price`, `signup`, `tags`.
- The `webtool` zsh function (in `programs.zsh.initContent`, both hosts) reads `name:`/`url:` from every web-tools `.md` and fuzzy-opens the chosen one (`fzf` → `open`). Keep `url:` accurate; override the catalog path with `$WEBTOOLS_DIR`.
- New tool → add its `.md`, then a row to its category `README.md`. New category/domain → create the folder + its `README.md` and link it from the parent index.
- Changelog lives in `docs/changelog/vX.Y.Z.md` (semver; `feat`/`fix`/`docs` header). Add an entry for user-facing changes.

---

## User Request

$ARGUMENTS

Read the relevant files, understand the current state, then execute. If unclear, ask for clarification.
